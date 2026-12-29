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
]
