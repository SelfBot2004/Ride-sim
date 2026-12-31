extends RefCounted
## Actual source static inspection only. No player teleport, operation or walking.
const REQUIRED_MODELS: Array[String] = ["velocity_station","velocity_train","velocity_track"]
const CHECKPOINT_ID := "velocity"
const LABEL_NOTICE := "Authored Velocity model preview — dimensions and public access unverified"
const VIEWS: Array[Dictionary] = [
	{"id":"boarding","label":"Velocity boarding platform and train","camera":Vector3(-9.088747978,4.219248581,-1.483761827),"target":Vector3(-12.463845064,3.274139784,0.535845827),"fov":67.0,"fill":true},
	{"id":"booth","label":"Velocity operator booth exterior","camera":Vector3(3.739199479,4.240283696,-3.071946224),"target":Vector3(2.743424640,4.532753754,0.840575168),"fov":60.0,"fill":true},
	{"id":"queue","label":"Velocity queue switchback","camera":Vector3(-14.231802305,3.030000019,4.946446101),"target":Vector3(-11.482457479,1.154052208,5.091266473),"fov":67.0,"fill":false},
	{"id":"tunnel","label":"Velocity corrugated pedestrian tunnel","camera":Vector3(-36.921916962,0.609000552,-3.166666667),"target":Vector3(-35.694175720,1.280637066,-6.995169004),"fov":65.0,"fill":false},
	# P16: curved rear yoke and wheel caps, closed visual derivative, exact camera clearance + 1,600 area-weighted front-facing target samples.
	# Transparent screen excluded from visual ray occlusion only; physical source clearance includes it.
	# Additional cameras are scenic/model observation only, never walkable access.
	{"id":"front_cowls","label":"Front end cowls and windscreens","camera":Vector3(4.226097441,3.910439174,-1.586238590),"target":Vector3(3.149789616,3.726638116,-1.316345796),"fov":60.0,"fill":true,"source_coach":8,"source_clearance_m":1.049414515,"source_visible_fraction":0.972500000},
	{"id":"cockpit","label":"Coach 04 cockpit and instrument details","camera":Vector3(-5.904934806,4.640238489,0.979845798),"target":Vector3(-5.488233465,3.657566558,0.367637757),"fov":56.0,"fill":true,"source_coach":4,"source_clearance_m":0.680070043,"source_visible_fraction":0.590000000},
	{"id":"rear_pads","label":"Opposite end rear pads and exhausts","camera":Vector3(-14.366675262,3.728552296,1.274744428),"target":Vector3(-13.070943267,3.599210709,0.257389046),"fov":60.0,"fill":true,"source_coach":1,"source_clearance_m":0.931439996,"source_visible_fraction":0.785000000},
	{"id":"wheel_face","label":"Opposite end outer decorative wheel face","camera":Vector3(-11.396143456,3.185716819,-0.516559687),"target":Vector3(-11.708563018,3.101199893,-0.052227541),"fov":38.0,"fill":true,"source_coach":1,"source_clearance_m":0.323821217,"source_visible_fraction":0.403125000},
	{"id":"connector","label":"Coach 03–04 inter-car connector","camera":Vector3(-7.111196901,4.190178827,-0.330020854),"target":Vector3(-7.042851356,2.765079026,0.149391801),"fov":26.0,"fill":true,"source_coach":3,"source_clearance_m":0.239372551,"source_visible_fraction":0.666250000},
	{"id":"launch_line","label":"Launch channel and cable","camera":Vector3(-58.055147213,5.035754159,-3.240789334),"target":Vector3(-56.545000000,3.149000000,-4.238000000),"fov":43.0,"fill":true,"source_clearance_m":1.258109202,"source_visible_fraction":0.840000000},
	{"id":"station_rollers","label":"Station trackside rollers","camera":Vector3(2.295062874,4.196208038,-1.313232460),"target":Vector3(4.164700000,2.400000000,-1.800000000),"fov":52.0,"fill":true,"source_clearance_m":0.422393793,"source_visible_fraction":0.345000000},
]
