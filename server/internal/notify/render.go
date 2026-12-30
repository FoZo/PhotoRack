package notify

import (
	"fmt"
	"strconv"
	"strings"
	"time"
	"unicode"
)

// Actions that are not audit actions.
const (
	ActionTest     = "test"
	ActionFailures = "failures"
	ActionNewLogin = "new_login"
)

// Message is a rendered event.
type Message struct {
	Title  string
	Body   string
	Urgent bool
	Event  Event
}

type text struct{ bg, en string }

var titles = map[string]text{
	ActionTest:                   {"Пробно известие", "Test notification"},
	ActionFailures:               {"Неуспешни опити за вход", "Failed sign-in attempts"},
	ActionNewLogin:               {"Вход от ново устройство или адрес", "Sign-in from a new device or address"},
	"login":                      {"Вход", "Sign-in"},
	"session_new_ip":             {"Отворена сесия се ползва от нов адрес", "An open session is used from a new address"},
	"password_changed":           {"Сменена парола", "Password changed"},
	"totp_disabled":              {"Двустепенната проверка е изключена", "Two-step verification turned off"},
	"passkey_added":              {"Добавен е passkey", "Passkey added"},
	"passkey_removed":            {"Премахнат е passkey", "Passkey removed"},
	"recovery_code_used":         {"Вход с код за възстановяване", "Sign-in with a recovery code"},
	"recovery_codes_regenerated": {"Нови кодове за възстановяване", "New recovery codes created"},
	"admin_password_reset":       {"Администратор смени парола", "Password reset by an administrator"},
	"admin_totp_reset":           {"Администратор изключи двустепенна проверка", "Two-step verification reset by an administrator"},
	"admin_user_create":          {"Нов потребител", "New user"},
	"admin_user_delete":          {"Изтрит потребител", "User deleted"},
	"admin_granted":              {"Нов администратор", "New administrator"},
	"admin_revoked":              {"Отнети администраторски права", "Administrator role removed"},
	"full_access_granted":        {"Даден пълен достъп до всички снимки", "Full access to all photos granted"},
	"allowed_ips_changed":        {"Променени разрешени адреси на профил", "Allowed addresses of an account changed"},
	"login_ip_denied":            {"Вярна парола от неразрешен адрес, входът е отказан", "Right password from an address that is not allowed, sign-in refused"},
	"session_ip_denied":          {"Отворена сесия е отказана от неразрешен адрес", "An open session was refused at an address that is not allowed"},
	"private_space_access":       {"Отворено чуждо лично пространство", "Another user's personal space was opened"},
	"login_as":                   {"Администратор влезе като друг потребител", "An administrator signed in as another user"},
	"admin_security":             {"Променени настройки за сигурност", "Security settings changed"},
	"backup_failed":              {"Резервното копие не успя", "A backup failed"},
	"link_create":                {"Нов публичен линк", "New public link"},
	"link_download":              {"Изтегляне през публичен линк", "Download through a public link"},
}

var labels = map[string]text{
	"user":    {"Потребител", "User"},
	"backup":  {"Копие", "Backup"},
	"target":  {"Засегнат профил", "Account concerned"},
	"ip":      {"IP адрес", "IP address"},
	"topip":   {"Най-много от IP адрес", "Most from IP address"},
	"device":  {"Устройство", "Device"},
	"time":    {"Час", "Time"},
	"count":   {"Опити", "Attempts"},
	"ips":     {"Различни адреси", "Different addresses"},
	"users":   {"Профили", "Accounts"},
	"unknown": {"несъществуващи имена", "names that do not exist"},
	"more":    {"и още", "and more:"},
	"blocked": {"Входът от засегнатите адреси е временно блокиран.", "Sign-in from the affected addresses is temporarily blocked."},
	"test":    {"Известията от PhotoRack работят.", "Notifications from PhotoRack work."},
}

func pick(t text, lang string) string {
	if lang == "en" {
		return t.en
	}
	return t.bg
}

// clean makes client-supplied text (device names) safe for a single line of a message.
func clean(s string, n int) string {
	s = strings.Map(func(r rune) rune {
		if unicode.IsControl(r) || r == unicode.ReplacementChar {
			return ' '
		}
		return r
	}, s)
	if rs := []rune(strings.TrimSpace(s)); len(rs) > n {
		return string(rs[:n]) + "..."
	} else {
		return string(rs)
	}
}

// Render builds the text of an event.
func Render(lang string, ev Event) Message {
	title, ok := titles[ev.Action]
	if !ok {
		title = text{ev.Action, ev.Action}
	}
	var lines []string
	add := func(label, v string) {
		if v != "" {
			lines = append(lines, pick(labels[label], lang)+": "+v)
		}
	}
	switch ev.Action {
	case ActionTest:
		lines = append(lines, pick(labels["test"], lang))
	case ActionFailures:
		add("count", strconv.Itoa(ev.Count))
		who := ev.Users
		more := len(who) - failMaxUsers
		if more > 0 {
			who = who[:failMaxUsers]
		}
		list := strings.Join(who, ", ")
		if more > 0 {
			list += fmt.Sprintf(" %s %d", pick(labels["more"], lang), more)
		}
		if ev.Unknown {
			if list != "" {
				list += ", "
			}
			list += pick(labels["unknown"], lang)
		}
		add("users", list)
		if ev.IPs > 1 {
			add("ips", strconv.Itoa(ev.IPs))
			add("topip", ev.IP)
		} else {
			add("ip", ev.IP)
		}
	case "backup_failed":
		add("backup", clean(ev.Target, 120))
	default:
		add("user", ev.User)
		add("target", ev.Target)
		add("ip", ev.IP)
		add("device", clean(ev.Device, 120))
	}
	add("time", ev.Time.Format("2006-01-02 15:04:05 MST"))
	if ev.Blocked {
		lines = append(lines, pick(labels["blocked"], lang))
	}
	return Message{Title: "PhotoRack: " + pick(title, lang), Body: strings.Join(lines, "\n"), Event: ev,
		Urgent: ev.Group == GroupFailures || ev.Group == GroupSessionIP || ev.Group == GroupAccount || ev.Group == GroupNewLogin}
}

// Device shortens a User-Agent to "browser on system"; unknown agents are passed on as they are.
func Device(name, ua string) string {
	if name != "" {
		return clean(name, 120)
	}
	find := func(pairs ...string) string {
		for i := 0; i < len(pairs); i += 2 {
			if strings.Contains(ua, pairs[i]) {
				return pairs[i+1]
			}
		}
		return ""
	}
	b := find("Edg/", "Edge", "OPR/", "Opera", "Firefox/", "Firefox", "Chrome/", "Chrome", "Safari/", "Safari")
	o := find("Windows", "Windows", "Android", "Android", "iPhone", "iPhone", "iPad", "iPad", "Mac OS X", "macOS", "Linux", "Linux")
	if b != "" && o != "" {
		return b + ", " + o
	}
	return clean(ua, 120)
}

func stamp(t time.Time) string { return t.UTC().Format(time.RFC3339) }
