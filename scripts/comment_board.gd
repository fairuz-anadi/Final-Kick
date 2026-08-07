extends Node
## Autoload ("CommentBoard"). A shared, public comment wall backed by Supabase.
##
## Supabase exposes every table as a REST endpoint, so the game talks to it
## directly over HTTPS with no backend of our own to write or host. The anon key
## below is *meant* to be public — it only grants what the table's row-level
## security policies allow, which here is "read all, insert a well-formed row,
## nothing else". It is not a secret and does not need hiding.
##
## Fill CONFIG in and the Comments entry appears in the menu; leave it empty and
## the whole feature stays hidden, so the game ships fine without a backend.

signal comments_loaded(comments: Array)
signal load_failed(message: String)
signal comment_posted(ok: bool, message: String)

## --- CONFIG: from the Supabase project "final kick" (Settings -> API Keys) --
## The publishable key is the browser-safe one — Supabase's own dashboard says
## "publishable keys can be safely shared publicly". It grants exactly what the
## comments table's RLS policies allow: read everything, insert one short
## well-formed row. It cannot update or delete, and it cannot touch anything
## else. The secret/service_role key is NOT here and must never be.
const SUPABASE_URL := "https://twyyeebqenzriavtyekv.supabase.co"
const SUPABASE_ANON_KEY := "sb_publishable_kAibzh13YUpR5Js7AZ-OOQ_g8D4KcLd"
## ---------------------------------------------------------------------------

const TABLE := "comments"
const MAX_NAME := 16
const MAX_BODY := 200
const MAX_RATING := 5
const FETCH_LIMIT := 50
## One post per player per this many seconds. Client-side only — it stops
## accidental double-sends and casual spam, not a determined attacker, which is
## why the table's own policy also caps length server-side.
const POST_COOLDOWN := 30.0

# Deliberately short and mild. A full profanity list is a losing arms race and
# a false-positive machine; this catches the lazy cases so a judge opening the
# board doesn't meet a slur on line one. Real moderation is deleting rows in
# the Supabase dashboard.
const BLOCKED_WORDS: PackedStringArray = [
	"fuck", "shit", "bitch", "cunt", "nigger", "faggot", "rape", "whore",
]

var _last_post_ms: int = -1000000

func is_configured() -> bool:
	return not SUPABASE_URL.is_empty() and not SUPABASE_ANON_KEY.is_empty()

func seconds_until_next_post() -> float:
	var elapsed: float = (Time.get_ticks_msec() - _last_post_ms) / 1000.0
	return maxf(0.0, POST_COOLDOWN - elapsed)

## Newest first. Emits comments_loaded with an Array of Dictionaries that each
## have "name", "body" and "created_at".
func fetch() -> void:
	if not is_configured():
		load_failed.emit("Comments are not set up yet.")
		return
	var url := "%s/rest/v1/%s?select=name,body,rating,created_at&order=created_at.desc&limit=%d" % [
		SUPABASE_URL, TABLE, FETCH_LIMIT]
	var request := _new_request()
	request.request_completed.connect(_on_fetch_done.bind(request))
	var err := request.request(url, _headers(), HTTPClient.METHOD_GET)
	if err != OK:
		request.queue_free()
		load_failed.emit("Could not reach the comment server.")

func _on_fetch_done(_result: int, code: int, _headers: PackedStringArray,
		body: PackedByteArray, request: HTTPRequest) -> void:
	request.queue_free()
	if code < 200 or code >= 300:
		load_failed.emit("Comment server returned %d." % code)
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Array):
		load_failed.emit("Comment server sent something unexpected.")
		return
	comments_loaded.emit(parsed as Array)

## Mean score and how many people gave one, from a list as returned by fetch().
## Comments posted without a rating are skipped rather than counted as zero —
## "no opinion" must not drag the average down.
func average_rating(comments: Array) -> Dictionary:
	var total := 0
	var count := 0
	for entry in comments:
		if not (entry is Dictionary):
			continue
		var score := int(entry.get("rating", 0))
		if score >= 1 and score <= MAX_RATING:
			total += score
			count += 1
	return {
		"average": (float(total) / float(count)) if count > 0 else 0.0,
		"count": count,
	}

## Validates locally, then inserts. Emits comment_posted(ok, message) — the
## message is player-facing either way, so it explains what to fix.
## `rating` is 1-5, or 0 for "commented but didn't rate".
func post(display_name: String, text: String, rating: int = 0) -> void:
	if not is_configured():
		comment_posted.emit(false, "Comments are not set up yet.")
		return

	var clean_name := _sanitise(display_name, MAX_NAME)
	var clean_body := _sanitise(text, MAX_BODY)

	if clean_name.is_empty():
		comment_posted.emit(false, "Type a name first.")
		return
	if clean_body.is_empty():
		comment_posted.emit(false, "Type a comment first.")
		return
	if _has_blocked_word(clean_name + " " + clean_body):
		comment_posted.emit(false, "Please keep it friendly.")
		return
	var wait := seconds_until_next_post()
	if wait > 0.0:
		comment_posted.emit(false, "Wait %d seconds before posting again." % ceili(wait))
		return

	var row := {"name": clean_name, "body": clean_body}
	# Out-of-range means "no rating", and the column is nullable, so the row
	# still posts. The table has its own 1-5 CHECK as the real guard.
	if rating >= 1 and rating <= MAX_RATING:
		row["rating"] = rating
	var payload := JSON.stringify(row)
	var request := _new_request()
	request.request_completed.connect(_on_post_done.bind(request))
	var headers := _headers()
	headers.append("Content-Type: application/json")
	headers.append("Prefer: return=minimal")
	var err := request.request(SUPABASE_URL + "/rest/v1/" + TABLE,
		headers, HTTPClient.METHOD_POST, payload)
	if err != OK:
		request.queue_free()
		comment_posted.emit(false, "Could not reach the comment server.")

func _on_post_done(_result: int, code: int, _headers: PackedStringArray,
		_body: PackedByteArray, request: HTTPRequest) -> void:
	request.queue_free()
	if code >= 200 and code < 300:
		_last_post_ms = Time.get_ticks_msec()
		comment_posted.emit(true, "Posted. Thanks!")
	elif code == 401 or code == 403:
		comment_posted.emit(false, "The comment server refused that.")
	else:
		comment_posted.emit(false, "Could not post right now (%d)." % code)

func _new_request() -> HTTPRequest:
	var request := HTTPRequest.new()
	request.timeout = 15.0
	add_child(request)
	return request

func _headers() -> PackedStringArray:
	return PackedStringArray([
		"apikey: " + SUPABASE_ANON_KEY,
		"Authorization: Bearer " + SUPABASE_ANON_KEY,
	])

## Trims, collapses newlines/tabs to spaces (so one comment can't take up the
## whole board) and clamps length.
func _sanitise(raw: String, limit: int) -> String:
	var out := raw.strip_edges()
	out = out.replace("\n", " ").replace("\r", " ").replace("\t", " ")
	while out.contains("  "):
		out = out.replace("  ", " ")
	if out.length() > limit:
		out = out.substr(0, limit)
	return out

func _has_blocked_word(text: String) -> bool:
	var lowered := text.to_lower()
	for word in BLOCKED_WORDS:
		if lowered.contains(word):
			return true
	return false

## "2026-08-06T14:22:11.123Z" -> "6 Aug". Falls back to an empty string rather
## than showing a raw timestamp if Supabase ever changes the format.
func format_date(iso: String) -> String:
	const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
		"Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var date_part := iso.split("T")[0]
	var bits := date_part.split("-")
	if bits.size() != 3:
		return ""
	var month := int(bits[1])
	if month < 1 or month > 12:
		return ""
	return "%d %s" % [int(bits[2]), MONTHS[month - 1]]
