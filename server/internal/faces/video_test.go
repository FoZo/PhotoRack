package faces

import (
	"context"
	"encoding/json"
	"io"
	"net/http"
	"os"
	"strconv"
	"strings"
	"testing"
)

func TestVideoFrameTimes(t *testing.T) {
	for _, c := range []struct {
		d    int64
		want string
	}{
		{0, "1000,0"},       // unknown length
		{1500, "750"},       // short: one frame in the middle
		{4000, "1000,3000"}, // one frame per two seconds
		{60000, "5000,15000,25000,35000,45000,55000"}, // at most VideoFrames
	} {
		var got []string
		for _, v := range VideoFrameTimes(c.d) {
			got = append(got, strconv.FormatInt(v, 10))
		}
		if strings.Join(got, ",") != c.want {
			t.Errorf("%d ms: %v, want %s", c.d, got, c.want)
		}
	}
}

func vunit(i int, tilt float32) []float32 {
	v := make([]float32, EmbeddingDim)
	v[i] = 1
	v[(i+1)%EmbeddingDim] = tilt
	return normalize(v)
}

func TestPickVideoFacesOnePerPerson(t *testing.T) {
	small := videoFace{DetectedFace{Box: [4]float64{0, 0, 0.05, 0.05}, Score: 0.95, Embedding: vunit(0, 0.1)}, 1000}
	big := videoFace{DetectedFace{Box: [4]float64{0, 0, 0.3, 0.3}, Score: 0.95, Embedding: vunit(0, 0.2)}, 3000}
	unsure := videoFace{DetectedFace{Box: [4]float64{0, 0, 0.6, 0.6}, Score: 0.5, Embedding: vunit(0, 0)}, 5000}
	other := videoFace{DetectedFace{Box: [4]float64{0.5, 0.5, 0.1, 0.1}, Score: 0.9, Embedding: vunit(7, 0)}, 1000}
	keep := pickVideoFaces([]videoFace{small, unsure, other, big}, 0.5)
	if len(keep) != 2 {
		t.Fatalf("kept %d faces, want 2", len(keep))
	}
	// The certain large face stands for the person, not the larger uncertain one.
	if keep[0].frameMs != 3000 || keep[1].frameMs != 1000 || keep[1].Embedding[7] == 0 {
		t.Fatalf("kept %+v", keep)
	}
}

func TestProcessVideoStoresOnePersonPerFace(t *testing.T) {
	e := newEnv(t)
	r, err := e.d.W.Exec(`INSERT INTO media(path,dir,name,stem,ext,category,size,mtime_ns,fp,taken_at,created_at,duration_ms,meta_state)
		VALUES('u1/v.mp4','u1','v.mp4','v','mp4','video',1,1,'vfp',100,1,6000,1)`)
	if err != nil {
		t.Fatal(err)
	}
	mid, _ := r.LastInsertId()
	// The "frame" is its moment as text; the fake ML service finds Ann in every frame (largest
	// in the second) and Bob only in the last one.
	e.svc.Frame = func(_ context.Context, _ MediaRef, atMs int64, out string) error {
		return os.WriteFile(out, []byte(strconv.FormatInt(atMs, 10)), 0o600)
	}
	client, calls := mlServer(t, "tok", func(w http.ResponseWriter, r *http.Request, _ int32) {
		b, _ := io.ReadAll(r.Body)
		at, _ := strconv.Atoi(string(b))
		size := 0.1
		if at == 3000 {
			size = 0.3
		}
		found := []DetectedFace{{Box: [4]float64{0.2, 0.2, size, size}, Score: 0.95, Embedding: vunit(0, float32(at)/100000)}}
		if at == 5000 {
			found = append(found, DetectedFace{Box: [4]float64{0.6, 0.2, 0.1, 0.1}, Score: 0.9, Embedding: vunit(9, 0)})
		}
		json.NewEncoder(w).Encode(map[string]any{"faces": found})
	})
	client.Token = "tok"
	e.svc.Client = client

	// Videos wait only while the admin setting is on.
	if q := e.svc.Queue(e.ctx); q != 0 {
		t.Fatalf("queue with videos off = %d", q)
	}
	e.d.W.Exec(`INSERT INTO kv(key,value) VALUES(?, 'true')`, KVVideos)
	if q := e.svc.Queue(e.ctx); q != 1 {
		t.Fatalf("queue with videos on = %d", q)
	}
	batch := e.svc.pending(e.ctx, 10)
	if len(batch) != 1 || batch[0].ID != mid || batch[0].DurationMs != 6000 {
		t.Fatalf("pending: %+v", batch)
	}
	if err := e.svc.processOne(e.ctx, batch[0]); err != nil {
		t.Fatal(err)
	}
	if *calls != 3 {
		t.Fatalf("ML calls = %d, want one per frame (3)", *calls)
	}
	rows, err := e.d.R.Query(`SELECT id,frame_ms,w FROM faces WHERE media_id=? ORDER BY frame_ms`, mid)
	if err != nil {
		t.Fatal(err)
	}
	var ids []int64
	var got []string
	for rows.Next() {
		var id, at int64
		var w float64
		rows.Scan(&id, &at, &w)
		ids = append(ids, id)
		got = append(got, strconv.FormatInt(at, 10)+"/"+strconv.FormatFloat(w, 'f', 1, 64))
	}
	rows.Close()
	if strings.Join(got, ",") != "3000/0.3,5000/0.1" {
		t.Fatalf("stored faces (frame/size): %v", got)
	}
	if q := e.svc.Queue(e.ctx); q != 0 {
		t.Fatalf("queue after the scan = %d", q)
	}
	// Scanned again (new content), the same faces keep their ids and so their names.
	e.d.W.Exec(`UPDATE media SET fp='vfp2' WHERE id=?`, mid)
	batch = e.svc.pending(e.ctx, 10)
	if len(batch) != 1 {
		t.Fatalf("pending after change: %+v", batch)
	}
	if err := e.svc.processOne(e.ctx, batch[0]); err != nil {
		t.Fatal(err)
	}
	var again []int64
	rows, _ = e.d.R.Query(`SELECT id FROM faces WHERE media_id=? ORDER BY frame_ms`, mid)
	for rows.Next() {
		var id int64
		rows.Scan(&id)
		again = append(again, id)
	}
	rows.Close()
	if len(again) != 2 || again[0] != ids[0] || again[1] != ids[1] {
		t.Fatalf("ids %v, want %v", again, ids)
	}
	// Frames are temporary.
	if left, _ := os.ReadDir(e.svc.frameDir()); len(left) != 0 {
		t.Fatalf("frames left behind: %d", len(left))
	}
}
