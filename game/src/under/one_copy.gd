extends RefCounted
## Two copies of this program would write over each other's life. The first one listens at a door and says its name to whoever knocks, the second one hears it and goes (start.gd).
## A file of its own, because static variables that the functions of start.gd itself use kept 289 files in memory at the end of an export, and tools/under/export.sh takes no program with an error in its log.

const OWN := "Housecat The Under"
const DOOR := 47261          ## only on this computer

static var _door: TCPServer
static var _guest: StreamPeerTCP


## True when another copy of this program answers. A port that somebody else uses or blocks must keep nobody from playing.
static func is_second(port: int) -> bool:
	_door = TCPServer.new()
	if _door.listen(port, "127.0.0.1") == OK: return false
	_door = null
	var knock := StreamPeerTCP.new()
	if knock.connect_to_host("127.0.0.1", port) != OK: return false
	var until := Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < until:
		knock.poll()
		if knock.get_status() == StreamPeerTCP.STATUS_ERROR or knock.get_status() == StreamPeerTCP.STATUS_NONE: return false
		if knock.get_status() == StreamPeerTCP.STATUS_CONNECTED and knock.get_available_bytes() >= OWN.length(): return knock.get_utf8_string(OWN.length()) == OWN
		OS.delay_msec(10)
	return false


static func keep_the_door(host: Node) -> void:
	if _door == null: return
	var t := Timer.new()
	t.name = "Door"
	t.wait_time = 0.2
	t.autostart = true
	t.ignore_time_scale = true
	t.process_mode = Node.PROCESS_MODE_ALWAYS          # the game rests in the background
	t.timeout.connect(answer)
	t.tree_exiting.connect(func() -> void:          # not later: at the very end of the program there is no network any more
		if _door: _door.stop()
		_door = null
		_guest = null)
	host.add_child(t)


static func answer() -> void:
	while _door and _door.is_connection_available():
		_guest = _door.take_connection()          # kept until the next one comes, or the words are gone with it
		_guest.put_data(OWN.to_utf8_buffer())
