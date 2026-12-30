package develop

import (
	"embed"
	"sync"
)

// The built-in films come from the RawTherapee Film Simulation Collection (CC BY-SA 4.0, see
// films/README.md), reduced to HaldCLUT level 6.

//go:embed films/*.png
var filmFiles embed.FS

// Film is a built-in film look.
type Film struct {
	ID   string // the file name without .png
	Name string
	BW   bool
}

// Films lists the built-in films in the order they are shown.
var Films = []Film{
	{"fuji-provia-100f", "Fuji Provia 100F", false},
	{"fuji-velvia-50", "Fuji Velvia 50", false},
	{"fuji-astia-100f", "Fuji Astia 100F", false},
	{"fuji-superia-400", "Fuji Superia 400", false},
	{"fuji-400h", "Fuji 400H", false},
	{"fuji-160c", "Fuji 160C", false},
	{"kodak-kodachrome-25", "Kodak Kodachrome 25", false},
	{"kodak-kodachrome-64", "Kodak Kodachrome 64", false},
	{"kodak-portra-160", "Kodak Portra 160", false},
	{"kodak-portra-400", "Kodak Portra 400", false},
	{"kodak-portra-800", "Kodak Portra 800", false},
	{"kodak-ektar-100", "Kodak Ektar 100", false},
	{"kodak-ektachrome-100-vs", "Kodak Ektachrome 100 VS", false},
	{"agfa-vista-200", "Agfa Vista 200", false},
	{"agfa-ultra-color-100", "Agfa Ultra Color 100", false},
	{"polaroid-px-70", "Polaroid PX-70", false},
	{"polaroid-690", "Polaroid 690", false},
	{"fuji-neopan-acros-100", "Fuji Neopan Acros 100", true},
	{"fuji-neopan-1600", "Fuji Neopan 1600", true},
	{"kodak-tri-x-400", "Kodak Tri-X 400", true},
	{"kodak-t-max-100", "Kodak T-Max 100", true},
	{"kodak-t-max-3200", "Kodak T-Max 3200", true},
	{"ilford-fp4-plus-125", "Ilford FP4 Plus 125", true},
	{"ilford-hp5-plus-400", "Ilford HP5 Plus 400", true},
	{"ilford-delta-3200", "Ilford Delta 3200", true},
	{"rollei-retro-80s", "Rollei Retro 80s", true},
}

var filmCache sync.Map // ID -> *LUT

// BuiltinFilm returns the table of a built-in film, or nil when there is none with this ID.
func BuiltinFilm(id string) (*LUT, error) {
	if l, ok := filmCache.Load(id); ok {
		return l.(*LUT), nil
	}
	for _, f := range Films {
		if f.ID != id {
			continue
		}
		b, err := filmFiles.ReadFile("films/" + id + ".png")
		if err != nil {
			return nil, err
		}
		l, err := ParseLUT(b)
		if err != nil {
			return nil, err
		}
		filmCache.Store(id, l)
		return l, nil
	}
	return nil, nil
}
