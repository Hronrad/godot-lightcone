# Copyright (c) 2027 Hronrad
# SPDX-License-Identifier: MPL-2.0

extends Control
# Drawn by the demo only. The addon has no HUD, hotkeys or input handlers.
const PAPER := Color("fff7df")
const ICE := Color("8bfcf1")
const ACCENT := Color("ffbb72")
const INK := Color(0.014,0.054,0.084,0.84)
var mono := SystemFont.new()
var han := SystemFont.new()
@onready var demo := get_node("../..")
@onready var lens := get_node("../../Eye/RelativisticLens")

func _ready() -> void:
	mono.font_names = ["SF Mono","Menlo","Consolas","DejaVu Sans Mono"]
	mono.font_weight = 600
	han.font_names = ["PingFang SC","Microsoft YaHei","Noto Sans CJK SC","WenQuanYi Micro Hei"]
	han.font_weight = 550

func _process(_delta: float) -> void:
	queue_redraw()

func label(pos: Vector2, msg: String, pt: int=15, color: Color=PAPER, chinese: bool=false, align: int=0) -> void:
	var font: Font = han if chinese else mono
	var x := roundf(font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x*align*0.5)
	var at := (pos-Vector2(x,0)).round()
	draw_string(font,at+Vector2(0,1),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,Color(0,0.04,0.07,0.5))
	draw_string(font,at,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,color)

func panel(r: Rect2) -> void:
	draw_rect(r,INK)
	draw_rect(r,Color(0.83,0.96,0.96,0.23),false,1.0)

func stop_at(pos: Vector2) -> int:
	if pos.y < size.y-89 or pos.y > size.y-35:
		return -1
	var idx := roundi((pos.x-size.x*0.5)/106.0+2.5)
	return idx if idx>=0 and idx<6 else -1

func _draw() -> void:
	var w := size.x
	var h := size.y
	var x := w*0.5
	var live: bool = lens.enabled
	var b: float = lens.beta if live else 0.
	var dop: float = lens.doppler_at(Vector2(x+0.05,h*0.5)) if b>0.00001 else 1.0
	var mode: String = {"native":"原始视角","single":"单视锥","panorama":"全景","panorama+rear":"全景 + 后向细节"}.get(lens.projection_mode,"")
	panel(Rect2(24,24,250,72))
	for i in 3:
		draw_arc(Vector2(52,59),11+5*i,PI*0.64,PI*2.36,72,ICE if i==0 else PAPER,1.5,true)
	draw_line(Vector2(30,59),Vector2(73,59),ACCENT,1.5,true)
	draw_circle(Vector2(60,59),3.,ACCENT)
	label(Vector2(88,54),"LIGHTCONE   /   01",14,ICE)
	label(Vector2(88,80),"第四面海  ·  落日栈桥",16,PAPER,true)
	panel(Rect2(w-272,24,248,72))
	label(Vector2(w-255,57),"%0.4f c"%b,24,ICE if live else PAPER)
	label(Vector2(w-40,55),"D %.2f"%dop,14,PAPER,false,2)
	label(Vector2(w-254,81),"定点观测" if demo.frozen else "自由飞行",14,ACCENT,true)
	label(Vector2(w-40,81),mode,14,PAPER,true,2)
	if demo.compare and live and b>0.00001:
		draw_line(Vector2(x,0),Vector2(x,h-100),Color(1,1,1,0.75),1.5)
		panel(Rect2(x-95,28,190,32))
		label(Vector2(x-48,50),"静止视角",14,PAPER,true,1)
		label(Vector2(x+48,50),"运动视角",14,ICE,true,1)
	var title := ("光谱开" if demo.chroma else "光谱关") + ("    ·    固定曝光" if lens.exposure==1 else "    ·    自动曝光")
	panel(Rect2(x-409,h-103,818,86))
	var y := h-72
	label(Vector2(x-390,y+6),"1 — 6",15,ICE)
	label(Vector2(x+389,y+6),"滚轮调速",14,ICE,true,2)
	for i in 6:
		var cx := x+106*(i-2.5)
		var hot: bool = demo.frozen and demo.preset==i and live and absf(b-demo.STOPS[i])<0.001
		draw_rect(Rect2(cx-49,y-17,98,34),Color(0.37,0.85,0.85,0.18) if hot else Color(0.93,0.96,1.0,0.055))
		if hot:
			draw_line(Vector2(cx-49,y+17),Vector2(cx+49,y+17),ICE,2.)
		label(Vector2(cx,y+5),["0","0.35","0.80","0.95","0.995","0.9999"][i]+" c",15,ICE if hot else PAPER,false,1)
	var hint := "WASD 飞行    点击环视    Esc 释放    B 反向    Tab 分屏    N 开关    C 光谱    F 曝光    R 重置    H 隐藏"
	if not demo.frozen:
		hint = "Shift 加速    空格上升    Ctrl 下降    点击环视    Esc 释放    Tab 分屏    N 开关    C 光谱    R 重置    H 隐藏"
	if not demo.chroma or lens.exposure==1:
		hint = title+"       C 光谱    F 曝光    Tab 分屏    N 开关    R 重置    H 隐藏"
	label(Vector2(x,h-30),hint,14,PAPER,true,1)
