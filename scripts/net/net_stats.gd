class_name NetStats
extends RefCounted
## Load figures for a running server (`--stats=SECONDS`), used by the load test
## and to see how full a real server is (D-043).

var _since: int = Time.get_ticks_usec()
var _tick_start: int = 0
var _last_tick: int = 0
var _ticks: PackedInt32Array = []  # microseconds of work per tick
var _worst_gap: int = 0


func begin_tick() -> void:
	_tick_start = Time.get_ticks_usec()
	if _last_tick > 0:
		_worst_gap = maxi(_worst_gap, _tick_start - _last_tick)
	_last_tick = _tick_start


func end_tick() -> void:
	_ticks.append(Time.get_ticks_usec() - _tick_start)


func elapsed() -> float:
	return (Time.get_ticks_usec() - _since) / 1000000.0


## One line of figures since the last report. `rate` is ticks actually run per
## second: below NetProtocol.TICK_RATE the server is overloaded and matches slow down.
func report(players: int, rooms: int, host: ENetConnection) -> String:
	var secs: float = elapsed()
	_ticks.sort()
	var n: int = maxi(1, _ticks.size())
	var total: int = 0
	for t: int in _ticks:
		total += t
	var sent: float = host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	var received: float = host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA)
	var line: String = "players=%d rooms=%d rate=%.1f tick_avg_ms=%.2f tick_p99_ms=%.2f worst_gap_ms=%.1f out_kB_s=%.1f in_kB_s=%.1f mem_MB=%.0f" % [
		players, rooms, _ticks.size() / secs, total / 1000.0 / n, (_ticks[int(n * 0.99)] if not _ticks.is_empty() else 0) / 1000.0,
		_worst_gap / 1000.0, sent / 1024.0 / secs, received / 1024.0 / secs, OS.get_static_memory_usage() / 1048576.0]
	_ticks.clear()
	_worst_gap = 0
	_since = Time.get_ticks_usec()
	return line
