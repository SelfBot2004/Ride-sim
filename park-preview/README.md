# Flamingo Land Ride Simulator — actual-model integration
Unofficial offline exploration and visual ride-operation prototype. No generic placeholders are instantiated. Actual authored ride, building and infrastructure GLBs from the preserved K33 master are delivered only in the private asset bundle. Public source alone loads EA survey terrain; missing models are absent. Documented dimensional HOLD remains; never real ride-control software or verified walking access.

Godot 4.8 Compatibility; 1 metre = 1 unit; EPSG:27700 E477811.6840217991 / N480005.8051896143 / ODN23, Godot X east/Y up/Z south.

P03 adds exact authored fence and ground-paving colliders with local chunk streaming, selected Hub exterior/deck and Cliff Hanger static collision, and a game-only Navigator visual operator controller using the existing authored carriage/disc animation. No gate/restraint or actual safety logic, no certified ride timings. The panel only opens around the loaded Navigator model. Velocity route reconstruction is held from animation until geometric clearance and coupler problems are resolved. Unfinished attractions stay absent.

Run main.tscn. Desktop WASD/mouse; touch controls on Android. MAP jumps to six terrain locations for game exploration only. Private assets must be imported before building. Actual models load/unload asynchronously with hysteresis. P01 generic scripts are historical source, never instantiated.

© OpenStreetMap contributors (ODbL, https://www.openstreetmap.org/copyright). Contains Environment Agency information © Environment Agency and/or database right (OGL v3.0, https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).
