shader_type canvas_item;
// Phản hồi của một nút (KiemTheMobile#416): vệt loang từ chỗ chạm, ánh kim chạy viền, viền sáng khi đang bật.
// Gắn thẳng lên hình của nút nên không thêm lần vẽ nào, và hiệu ứng nằm gọn trong nét của hình.
uniform sampler2D vet : repeat_enable, filter_linear;    // vet-muc.png
uniform vec4 o = vec4(0.0,0.0,100.0,100.0);              // chỗ của nút trên canvas: x, y, rộng, cao
uniform vec2 cham = vec2(0.0);                           // chỗ chạm trên canvas
uniform float bo = 12.0;                                 // bán kính góc, nửa cạnh ngắn là hình tròn, âm là hình thoi
uniform float giu = 0.0;                                 // 1 là đang giữ
uniform float loang = 1.0;                               // 0 là vừa chạm, 1 là vệt đã tan
uniform float quet = 1.0;                                // 0 là ánh bắt đầu chạy, 1 là đã qua
uniform float bat = 0.0;                                 // 1 là nút đang bật
uniform vec4 mau : source_color = vec4(0.1,0.13,0.15,0.6);   // màu vệt loang, a là độ đậm
uniform vec4 anh : source_color = vec4(1.0,0.86,0.55,0.8);   // ánh kim, a là độ sáng
uniform float cong = 0.0;                                // 0: vệt che như mực, 1: vệt cộng sáng như ngọc
uniform float than = 0.15;                               // phần ánh kim lướt cả trong thân nút
varying vec2 cho;

void vertex() {
	cho = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;
}

void fragment() {
	vec2 nua = o.zw*0.5;
	vec2 p = cho-o.xy-nua;
	float ngan = min(nua.x,nua.y);
	vec3 ra = COLOR.rgb;
	// Vệt loang: mép lan theo thớ giấy, mực đọng lại thành viền rồi nhạt dần.
	float mep = loang*1.5-length(cho-cham)/(nua.x+ngan)+(texture(vet,cho/(ngan*3.0)).r-0.5)*0.55;
	float phu = smoothstep(0.0,0.16,mep);
	float lop = mau.a*(1.0-loang)*phu*(1.0-0.55*smoothstep(0.1,0.34,mep));
	ra = mix(ra,mix(mau.rgb,ra+mau.rgb,cong),lop);
	// Khoảng cách tới mép: chữ nhật bo góc, tròn hoặc thoi.
	vec2 q = abs(p)-nua+max(bo,0.0);
	float xa = bo<0.0 ? (abs(p.x)/nua.x+abs(p.y)/nua.y-1.0)*ngan*0.7 : min(max(q.x,q.y),0.0)+length(max(q,0.0))-bo;
	float vien = smoothstep(ngan*0.2,0.0,abs(xa+ngan*0.07));
	float dai = smoothstep(0.42,0.0,abs(dot(p/nua,vec2(0.72,0.38))-quet*3.4+1.7));
	float xoay = fract(atan(p.y,p.x)/TAU*2.0-TIME*0.22);
	float sang = dai*max(vien,than)+giu*vien*0.4+bat*vien*(0.22+0.78*smoothstep(0.55,1.0,xoay)*smoothstep(1.0,0.94,xoay));
	COLOR.rgb = ra*(1.0+giu*0.1*cong)+anh.rgb*anh.a*sang;
}
