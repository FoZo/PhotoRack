package api

import "strings"

// rootNames are the names of the built-in top folders in the language of the user:
// /personal, /shared, /with-me and /users. English is what the listing is made with.
var rootNames = map[string][4]string{
	"bg": {"Лични", "Споделени", "Споделени с мен", "Всички потребители"},
	"es": {"Personal", "Compartido", "Compartido conmigo", "Todos los usuarios"},
	"fr": {"Personnel", "Partagé", "Partagé avec moi", "Tous les utilisateurs"},
	"de": {"Persönlich", "Geteilt", "Mit mir geteilt", "Alle Benutzer"},
	"pt": {"Pessoal", "Compartilhado", "Compartilhado comigo", "Todos os usuários"},
	"ru": {"Личное", "Общее", "Доступные мне", "Все пользователи"},
	"zh": {"个人", "共享", "与我共享", "所有用户"},
	"ja": {"個人", "共有", "共有アイテム", "すべてのユーザー"},
	"ar": {"شخصي", "مشترك", "تمت مشاركته معي", "كل المستخدمين"},
	"hi": {"निजी", "शेयर किए गए", "मेरे साथ शेयर किए गए", "सभी यूज़र"},
	"it": {"Personale", "Condiviso", "Condivisi con me", "Tutti gli utenti"},
	"tr": {"Kişisel", "Paylaşılan", "Benimle paylaşılanlar", "Tüm kullanıcılar"},
	"uk": {"Особисте", "Спільне", "Надано мені", "Усі користувачі"},
	"pl": {"Osobiste", "Udostępnione", "Udostępnione dla mnie", "Wszyscy użytkownicy"},
	"nl": {"Persoonlijk", "Gedeeld", "Gedeeld met mij", "Alle gebruikers"},
	"el": {"Προσωπικά", "Κοινόχρηστα", "Κοινόχρηστα με εμένα", "Όλοι οι χρήστες"},
	"ro": {"Personal", "Partajat", "Partajate cu mine", "Toți utilizatorii"},
}

// localizeRoots translates the built-in folder names of a listing.
func (res *browseResult) localizeRoots(lang string) {
	base, _, _ := strings.Cut(strings.ToLower(lang), "-")
	names, ok := rootNames[base]
	if !ok {
		return
	}
	set := func(path string, name *string) {
		switch path {
		case "/personal":
			*name = names[0]
		case "/shared":
			*name = names[1]
		case "/with-me":
			*name = names[2]
		case "/users":
			*name = names[3]
		}
	}
	set(res.Path, &res.Name)
	for i := range res.Folders {
		set(res.Folders[i].Path, &res.Folders[i].Name)
	}
	for i := range res.Breadcrumbs {
		set(res.Breadcrumbs[i].Path, &res.Breadcrumbs[i].Name)
	}
}
