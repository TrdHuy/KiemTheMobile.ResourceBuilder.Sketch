shader_type canvas_item;
// Hiện hoặc tan như mực thấm giấy (KiemTheMobile#416), cho thông báo, bảng nhiệm vụ, cửa sổ.
// Gắn ở node cha, các con dùng chung vật liệu (use_parent_material), nên cả bảng loang một lượt mà không vẽ thêm.
uniform sampler2D vet : repeat_enable, filter_linear;    // vet-muc.png
uniform vec4 o = vec4(0.0,0.0,100.0,100.0);              // vùng loang trên canvas
uniform float hien = 1.0;                                // 0 là chưa có gì, 1 là hiện đủ
uniform float quet = 0.0;                                // 0: loang từ giữa ra, 1: quét như nét chổi từ trái sang
uniform vec4 muc : source_color = vec4(0.08,0.1,0.12,0.75);
varying vec2 cho;

void vertex() {
	cho = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;
}

void fragment() {
	vec2 p = (cho-o.xy)/o.zw;
	float canh = min(o.z,o.w);
	vec2 k = (p-0.5)*vec2(1.0,mix(1.0,o.w/o.z,0.5));
	float xa = mix(length(k)*1.75,p.x,quet);
	float n = mix(texture(vet,cho/(canh*1.6)).r,texture(vet,vec2(cho.x/(canh*9.0),cho.y/(canh*1.3))).g,quet)-0.5;
	float mep = hien*1.55-0.12-xa+n*0.5;
	float ro = smoothstep(0.0,0.07,mep);
	COLOR.rgb = mix(COLOR.rgb,muc.rgb,muc.a*(1.0-smoothstep(0.05,0.3,mep))*step(hien,0.999));
	COLOR.a *= ro;
}
