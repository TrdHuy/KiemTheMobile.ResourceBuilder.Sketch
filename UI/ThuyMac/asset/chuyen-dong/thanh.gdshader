shader_type canvas_item;
// Lớp phủ thanh máu (KiemTheMobile#416): vệt trễ khi mất máu, ánh ngọc khi hồi, nhịp đỏ khi sắp cạn. Không có gì để vẽ thì ẩn.
uniform sampler2D vet : repeat_enable, filter_linear;    // vet-muc.png
uniform float day = 1.0;                                 // mức hiện tại
uniform float tre = 1.0;                                 // mức cũ, lớn hơn day là đang mất
uniform float hoi = 0.0;                                 // 1 là vừa hồi
uniform float nguy = 0.0;                                // 0..1, độ đỏ của nhịp máu thấp
uniform vec2 co = vec2(400.0,20.0);

void fragment() {
	vec2 p = UV*co;
	float day_x = day*co.x;
	float so = (texture(vet,p/90.0).r-0.5)*co.y*0.7;
	float doc = smoothstep(0.0,0.14,UV.y)*smoothstep(1.0,0.86,UV.y);
	float nhon = min(p.x,co.x-p.x)-abs(p.y-co.y*0.5);       // hai đầu thanh nhọn
	doc *= smoothstep(0.0,1.5,nhon);
	float vet_tre = step(day_x,p.x)*smoothstep(0.0,3.0,tre*co.x-p.x+so*step(0.001,tre-day));
	vec4 ra = vec4(mix(vec3(0.86,0.36,0.24),vec3(1.0,0.86,0.62),smoothstep(day,max(tre,day+0.001),UV.x)),vet_tre*0.9);
	float dau = smoothstep(co.y*2.2,0.0,abs(p.x-day_x+co.y))*step(p.x,day_x);
	ra = mix(ra,vec4(0.8,1.0,0.88,0.9),hoi*dau);
	float ria = 1.0-smoothstep(0.0,0.42,min(UV.y,1.0-UV.y));
	ra = mix(ra,vec4(1.0,0.2,0.12,1.0),nguy*max(ria*0.85,0.3*step(p.x,day_x)));
	ra.a *= doc;
	COLOR = ra*COLOR;
}
