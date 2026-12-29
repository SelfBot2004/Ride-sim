extends RefCounted
## Optional game tutorial. Only confirmed game-controller transitions count.
## Never simulates or claims real park safety, dispatch, restraint or fault logic.
var enabled:=false
var stage:="OFF"
var runs:=0
var last_feedback:=""

static func _valid(s:Dictionary)->bool:
	return s.get("game_only")==true and s.get("state") in ["UNBOUND","IDLE","LOADING","READY","RUNNING","STOPPED","COMPLETE","ERROR"]

static func _progress_valid(s:Dictionary)->bool:
	var p:Variant=s.get("visual_progress")
	return (p is int or p is float) and is_finite(float(p)) and float(p)>=0.0 and float(p)<=1.0

func set_enabled(value:bool,snapshot:Dictionary)->void:
	enabled=value
	last_feedback=""
	if not enabled:
		stage="OFF";return
	if not _valid(snapshot) or snapshot.get("state") in ["UNBOUND","ERROR"]:
		stage="UNAVAILABLE";return
	stage="LOAD" if snapshot.state=="IDLE" else "JOIN"

func observe(s:Dictionary)->void:
	if not enabled:return
	if not _valid(s) or s.get("state") in ["UNBOUND","ERROR"]:
		stage="UNAVAILABLE";return
	var state:String=s.state
	if stage=="UNAVAILABLE":
		stage="LOAD" if state=="IDLE" else "JOIN"
		return
	if stage=="JOIN":
		if state=="IDLE":stage="LOAD";last_feedback=""
		return
	if stage=="WAIT_READY" and state=="READY":
		stage="PLAY";return
	if stage=="FINISH" and state=="COMPLETE":
		if _progress_valid(s) and float(s.visual_progress)>=0.999:stage="UNLOAD"
		else:stage="JOIN"
		return
	if stage=="PAUSE" and state=="COMPLETE":
		stage="SKIPPED";last_feedback="Pause step missed. Finish and retry.";return
	# If UI did not observe a successful action transition, never award a run.
	var expected:Dictionary={"LOAD":"IDLE","WAIT_READY":"LOADING","PLAY":"READY","PAUSE":"RUNNING","EARLY_PAUSE":"STOPPED","RESUME":"STOPPED","FINISH":"RUNNING","RESUME_FINISH":"STOPPED","UNLOAD":"COMPLETE","SKIPPED":"COMPLETE"}
	if stage=="OFF" or expected.get(stage,"")!=state:
		stage="LOAD" if state=="IDLE" else "JOIN"
		last_feedback=""

## Called only after a true response from the injected actual controller.
## Checks both snapshots; a failed command or skipped transition earns nothing.
func accepted(action:String,before:Dictionary,after:Dictionary)->void:
	if not enabled:return
	if not _valid(before) or not _valid(after):stage="UNAVAILABLE";return
	var b:String=before.state;var a:String=after.state
	if action=="reset" and a=="IDLE":
		stage="LOAD";last_feedback="Practice reset.";return
	if action=="load" and stage=="LOAD" and b=="IDLE" and a=="LOADING":
		stage="WAIT_READY";last_feedback="";return
	if action=="start" and stage=="PLAY" and b=="READY" and a=="RUNNING":
		stage="PAUSE";return
	if action=="stop" and stage=="PAUSE" and b=="RUNNING" and a=="STOPPED":
		if _progress_valid(after) and float(after.visual_progress)>0.001 and float(after.visual_progress)<1.0:
			stage="RESUME"
		else:
			stage="EARLY_PAUSE"
		return
	if action=="start" and stage=="EARLY_PAUSE" and b=="STOPPED" and a=="RUNNING":
		stage="PAUSE";return
	if action=="start" and stage in ["RESUME","RESUME_FINISH"] and b=="STOPPED" and a=="RUNNING":
		stage="FINISH";return
	if action=="stop" and stage=="FINISH" and b=="RUNNING" and a=="STOPPED":
		stage="RESUME_FINISH";return
	if action=="unload" and b=="COMPLETE" and a=="IDLE":
		if stage=="UNLOAD" and _progress_valid(before) and float(before.visual_progress)>=0.999:
			runs+=1;last_feedback="Practice complete! Repeat when ready."
		else:
			last_feedback="Demo finished. Practice sequence not completed."
		stage="LOAD";return
	# Unexpected but legitimate free-play commands are allowed; rejoin from IDLE.
	stage="LOAD" if a=="IDLE" else "JOIN"
	last_feedback=""

func get_view(s:Dictionary)->Dictionary:
	var hint:=""
	var recommend:=""
	if not enabled:return {"enabled":false,"stage":"OFF","runs":runs,"hint":"","recommended":""}
	match stage:
		"UNAVAILABLE":hint="Practice unavailable: authored controller not ready."
		"JOIN":
			hint="Finish or reset this demo; practice begins at Idle."
			if s.get("can_unload")==true:recommend="unload"
			elif s.get("can_stop")==true:recommend="stop"
			elif s.get("can_reset")==true:recommend="reset"
		"LOAD":hint=last_feedback if not last_feedback.is_empty() else "1/5  Load the game demo.";recommend="load"
		"WAIT_READY":hint="1/5  Wait for game loading to finish."
		"PLAY":hint="2/5  Play the authored visual clip.";recommend="start"
		"PAUSE":hint="3/5  Pause once the visual clip has moved.";recommend="stop"
		"EARLY_PAUSE":hint="3/5  Too early. Resume, then pause while moving.";recommend="start"
		"RESUME":hint="4/5  Resume the paused visual clip.";recommend="start"
		"FINISH":hint="4/5  Let the authored animation finish."
		"RESUME_FINISH":hint="4/5  Resume to finish the visual clip.";recommend="start"
		"UNLOAD":hint="5/5  Finish / unload the completed demo.";recommend="unload"
		"SKIPPED":hint="Pause missed. Finish / unload to try again.";recommend="unload"
	if runs>0:hint+="  •  Practice runs: %d" % runs
	var flags:Dictionary={"load":"can_load","start":"can_start_or_resume","stop":"can_stop","reset":"can_reset","unload":"can_unload"}
	if not recommend.is_empty() and s.get(flags[recommend])!=true:recommend=""
	return {"enabled":enabled,"stage":stage,"runs":runs,"hint":hint,"recommended":recommend}
