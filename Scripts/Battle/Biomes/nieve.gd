extends Biome

var _train: Sprite2D
var _hut := 0.0
var _trees := 0.0
var _storm := false
var _start := 0.0


func chalk() -> Color:
	return Color("355579")


func back_svg() -> String:
	_storm = rng.randf() < 0.5 and turn == 1
	_hut = rng.randf_range(174, 235)
	if rng.randf() < 0.5:
		_hut = 1152 - _hut
	_trees = 1152 - _hut
	_start = rng.randf_range(350, 570)
	var sky := ["#499ad1", "#ebf9fc"]
	if turn:
		sky = ["#516983", "#c5dade"] if _storm else ["#111935", "#5665ac"]
	var s := """<defs><linearGradient id="sky" x2="0" y2="1"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>
<path fill="url(#sky)" d="M-200 -110H1352V200H-200Z"/>""" % sky
	if turn and not _storm:
		for i in 95:
			s += '<circle fill="#efefff" cx="%d" cy="%d" r="%.1f"/>' % [rng.randi_range(-200,1352),rng.randi_range(-110,90),rng.randf_range(.5,1.6)]
	for r in [75,52,32]:
		s += '<circle fill="#fff5c8" cx="%d" cy="50" r="%d" opacity="%.2f"/>' % [_trees,r,.95 if r == 32 else .18]
	return s


func _ridge() -> String:
	var s := ""
	for row in 2:
		for i in 10:
			var h := rng.randf_range(.6,1.15) - row * .24
			s += """<g transform="translate(%d 159) scale(1 %.2f)">
<path fill="%s" d="M-176 10L-85 -53L-63 -56L0 -121L49 -81L66 -79L170 10Z"/>
<path fill="#375583" opacity=".53" d="M0 -121L49 -81L66 -79L170 10H-35L10 -57L-8 -50Z"/>
<path fill="%s" d="M-63 -56L0 -121L49 -81L66 -79L89 -59L50 -67L58 -52L16 -87L2 -74L-4 -91L-48 -38L-37 -64Z"/>
<path fill="#b9e3fa" opacity=".44" d="M-116 -30L-65 -53L-82 -30L-51 -43L-121 2ZM20 -64L42 -38L30 -41L58 0H43Z"/></g>""" % [i*190-260+rng.randi_range(-52,52),h,["#95bad5","#7399be"][row],"#daeaf2" if not turn else "#a5bedd"]
	for i in 130:
		s += '<path transform="translate(%d 154) scale(1 %.2f)" fill="#395d76" d="M-15 0L-5 -15H-10L0 -35L10 -15H5L15 0Z"/>' % [i*13-215,rng.randf_range(.45,1.25)]
	s += """<path fill="#b8cede" d="M-200 148H1352V190H-200Z"/><path fill="#516781" d="M-200 155H1352V161H-200Z"/>
<path fill="#71adcb" d="M-200 162H1352V190H-200Z"/>"""
	for i in 44:
		s += '<path stroke="#bce9f1" stroke-width="2" d="M%d %dh%d"/>' % [rng.randi_range(-210,1352), rng.randi_range(164,181),rng.randi_range(20,90)]
	return s


func land_svg() -> String:
	var s := """<defs>
<linearGradient id="ice" x2="0" y2="1"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>
<g id="fir" stroke="#273852" stroke-width="3.5" stroke-linejoin="round"><path fill="#695361" d="M-6 0V-30H6V0Z"/>
<path fill="#306174" d="M0 -109L22 -72H14L33 -44L22 -45L44 -15Q0 -5 -44 -15L-22 -45L-33 -44L-14 -72H-22Z"/>
<path fill="#daeaf3" d="M-25 -45L-39 -24Q-24 -20 -10 -27Q4 -15 12 -27Q22 -20 36 -25L23 -45ZM-14 -75L-30 -51Q-20 -44 -7 -53Q9 -39 28 -52L13 -75ZM-22 -75Q-11 -67 -2 -76Q9 -68 21 -75L3 -110Q0 -115 -4 -109Z"/>
<path stroke="none" fill="#7399be" d="M1 -105L18 -76L8 -76ZM6 -68L23 -52L15 -51ZM13 -41L31 -26L20 -27Z"/></g>
<g id="wind"><path fill="#668cad" d="M-68 5Q-10 -8 75 1L12 1Z"/><path fill="#edf6fa" d="M-58 6L20 2L38 4Z"/></g>
<g id="icechip"><path fill="#6c8fab" d="M-16 0L-6 -4L10 0ZM8 4L15 0L23 3Z"/></g>
<g id="pole" stroke="#33364c" stroke-width="3"><path fill="#f2a65a" d="M-4 0V-43H4V0Z"/><path fill="#f4e3bd" d="M-4 -14V-24H4V-14Z"/><circle cy="-44" r="6" fill="#eb6042"/></g></defs>
<path fill="url(#ice)" d="M-200 172Q100 163 340 177T860 176T1352 170V760H-200Z"/>
<path fill="#edf3fb" opacity=".29" d="M-200 203Q300 175 700 196T1352 189V219Q780 190 -200 243ZM-200 382Q300 315 1352 298Q480 351 -200 404Z"/>
<path fill="#668eb2" opacity=".11" d="M-200 486Q450 450 1352 400V465Q560 462 -200 561Z"/>""" % (["#dce4ec","#a8bfd4"] if not turn else ["#b2c7dc","#869bbd"])
	s += strew(["wind"],62,202,600,1,'opacity=".36"') + strew(["icechip"],70,200,600,.8,'opacity=".3"')
	for x in [-110, _hut-85,_hut+75,_trees, _trees+50,1240]:
		for j in 3:
			s += stand("fir",x+j*24-24,187+j*3,2.1 if j == 1 else rng.randf_range(1.05,1.65))
	s += """<g transform="translate(%d 192)" stroke="#322c40" stroke-width="3" stroke-linejoin="round">
<path fill="#a15341" d="M-44 0V-51H44V0Z"/><path stroke="#743e39" d="M-43 -13H43M-43 -24H43M-43 -35H43"/>
<path fill="#683e42" d="M19 -54V-87H31V-54ZM-55 -45L0 -86L55 -45Z"/>
<path fill="#dce4ec" d="M-57 -49L-5 -89Q0 -93 7 -88L57 -49Q59 -39 46 -44L0 -76L-46 -43Q-60 -38 -57 -49Z"/>
<path fill="#553943" d="M-10 0V-34H10V0Z"/><path fill="%s" d="M-36 -34H-17V-15H-36ZM17 -34H36V-15H17Z"/><path d="M-27 -34V-15M27 -34V-15"/></g>
<g transform="translate(%d 200)" stroke="#31415a" stroke-width="2.4" fill="#ecf7fb">
<path fill="none" d="M-26 -21L0 -12L25 -22M20 -20L20 -26M-20 -19L-21 -25"/><circle cy="-14" r="16"/><circle cy="-37" r="12"/><path fill="#f06b41" d="M-13 -30L14 -29V-24H-14ZM-4 -36L-21 -32L-4 -31Z"/><path fill="#304164" d="M-15 -46H15V-49H10V-60H-9V-49H-15Z"/><circle cx="-5" cy="-40" r="1"/><circle cx="3" cy="-40" r="1"/><circle cy="-16" r="1.5"/><circle cy="-9" r="1.5"/></g>""" % [_hut,"#ffcf61" if turn else "#7ea8c9",1082 if _trees>576 else 70]
	for x in [78 if _hut<576 else 147,400,753,1005 if _hut<576 else 1074]:
		s += stand("pole",x,201,1.4)
	for row in 3:
		for i in 14:
			s += '<g transform="translate(%d %d) scale(%.2f 1)"><path fill="%s" d="M-150 200Q-132 70 -86 34Q-45 -27 13 6Q62 -9 86 36Q132 72 150 200Z"/><path fill="none" stroke="#516b8a" stroke-width="3" stroke-linecap="round" d="M-150 200Q-132 70 -86 34Q-45 -27 13 6Q62 -9 86 36Q132 72 150 200"/><path fill="#e1eff9" opacity=".7" d="M-73 26Q-40 -17 10 8Q-29 1 -73 26Z"/></g>' % [i*130-240+row*36,rng.randi_range(580,619)+row*46,rng.randf_range(.94,1.33),["#b9d1e4","#8faecc","#688caf"][row]]
	return s + strew(["wind"],32,615,750,1,'opacity=".45"')


func build() -> void:
	if turn and not _storm:
		surface(Rect2(-200,-110,1552,228), """shader_type canvas_item;
uniform float seconds;
void fragment(){
	float x=UV.x*13.0+seconds*.24;
	float y=.69+.09*sin(x)+.035*sin(2.4*x+seconds*.4)-UV.y;
	COLOR=vec4(mix(vec3(.35,.99,.85),vec3(.69,.46,1.),smoothstep(.0,.3,y)),smoothstep(-.04,.02,y)*(1.-smoothstep(.02,.4,y))*(.49+.09*sin(x*23.+sin(x*5.))+.07*sin(8.*x)));
}""",far)
	var ridge := sprite(_bake(_ridge(),Rect2(-200,0,1552,200),1.5),Vector2(576,100),1552,far)
	if turn:
		ridge.modulate = Color("98acca")
	var train := """<path fill="#424059" d="M8 62H274V69H8Z"/>
<path fill="#c74a36" d="M185 61V15H224V61ZM222 31H271V61H222Z"/>
<path fill="#334564" d="M178 16V9H230V16ZM245 31V18L240 10H261L256 18V31ZM265 30H276V60H265Z"/>
<path fill="#ffcf63" d="M192 23H214V42H192ZM231 31H238V60H231Z"/><circle cx="276" cy="39" r="6" fill="#ffe998"/>
<path fill="#f2a65a" d="M275 52L304 77H268Z"/><path d="M280 64L291 75M274 66L282 75"/>"""
	for x in [5,94]:
		train += '<g transform="translate(%d 0)"><path fill="#306783" d="M2 25H81V62H2Z"/><path fill="#dce4ec" d="M0 26Q0 17 10 17H74Q84 17 84 26Z"/><path fill="#ffd47a" d="M9 33H25V48H9ZM34 33H50V48H34ZM59 33H75V48H59Z"/><path stroke="#f2a65a" d="M5 55H79"/></g>' % x
	for x in [22,70,111,159,199,223,248]:
		train += '<circle cx="%d" cy="68" r="10" fill="#53556b"/><circle cx="%d" cy="68" r="4" fill="#f5b556"/>' % [x,x]
	_train = sprite(piece("polar",Vector2(310,82),train,3),Vector2.ZERO,310,far)
	_train.position = Vector2(_start,116)
	var sources := [Vector2(95,-33),Vector2(_hut+25,105),Vector2(145,36),Vector2(_trees,120)]
	for j in sources.size():
		var source: Vector2 = sources[j]
		motes(FxArt.tex("disco"),8,"""
	float t=fract(i*.125+seconds*%f);
	at=vec2(%f,%f)+vec2(%s);
	size=%s;
	alpha=sin(t*3.14159)*.78;
""" % [[.36,.26,1.3,.22][j],source.x,source.y,["-120.*t,-66.*t","-44.*t,-60.*t","30.*t,-sin(t*3.14)*r1*29.","r1*32.-16.,65.*t*t"][j],"9.+28.*t" if j<2 else "3.+8.*r2"],_train if j%2==0 else near,Color("ebf6ff"))
	var flake := FxArt.tex("disco")
	if _storm:
		flake = piece("ventisca",Vector2(48,48),'<path fill="#f3faff" stroke="none" d="M1 17L46 25Q49 32 41 31Z"/>')
	motes(flake,56,"""
	at=vec2(mod(r1*1560.+seconds*%f+9.*sin(seconds+i),1560.)-200.,mod(r2*870.+seconds*(24.+r1*28.),870.)-110.);
	size=(2.+r1*4.)*%f; alpha=.74;
""" % [155.0 if _storm else 12.0,4.0 if _storm else 1.0],near,Color("f3faff"))


func move(_delta: float) -> void:
	_train.position.x = fposmod(_start+400+time*29,2000)-400
