shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòm khí vàng nâu quanh người, dệt từ nhiều vành tròn mờ xếp chồng trôi chậm xuống, trên kín dưới thưa. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 100.0, 1) = 54.0; // Vòm rộng
uniform float cao : hint_range(40.0, 190.0, 1) = 126.0; // Vòm cao
uniform float so_vanh : hint_range(6.0, 26.0, 1) = 16.0; // Số vành
uniform float vanh_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành khí
uniform float nen_vom : hint_range(0.0, 2.0, 0.01) = 1.0; // Nền vòm

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.30, 0.26, 0.05); // Màu đậm
uniform vec3 giua : source_color = vec3(0.52, 0.44, 0.07); // Màu chính
uniform vec3 sang : source_color = vec3(0.70, 0.46, 0.10); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);vec4 o=vec4(0.0);float R=ban_kinh,T=-cao*0.5,h=min_hat(p/1.6);
	// nền: vai vòm tròn, đậm trên đỉnh rồi rỗng dần ở giữa
	vec2 a=p-vec2(0.0,T+R*0.96);float da=length(vec2(a.x,min(a.y,0.0)))/(R*0.97),th=1.0-smoothstep(0.94,1.02,da),y=(p.y-T)/cao;o=vec4(mix(toi,giua,0.55),0.70)*th*(1.0-smoothstep(0.18,0.52,y-0.18*smoothstep(0.35,0.95,abs(p.x)/R)))*(0.50+0.35*h)*0.80*nen_vom;
	float f=0.0,m=0.0;for(float i=0.0;i<so_vanh;i+=1.0){float u=fract((i+t)/so_vanh),r=R*(u<0.30?mix(0.55,1.0,sin(u/0.30*1.5708)):mix(1.0,0.72,smoothstep(0.36,0.60,u))),k=sin(u*3.1416);vec2 q=(p-vec2(0.0,mix(T+R*0.62,-T-R*0.54,pow(u,0.80))))/vec2(1.0,0.80);float l=length(q),g=atan(q.y,q.x),s=0.42+0.58*smoothstep(-0.5,0.8,abs(cos(g))+(u<0.5?-0.35:0.35)*sin(g));
		f+=(exp(-pow((l-r)/1.1,2.0))+0.45*exp(-pow((l-r*0.955)/1.0,2.0)))*k*s;m+=smoothstep(r*0.72,r*0.98,l)*(1.0-smoothstep(r*0.99,r*1.01,l))*k*s;}
	o=cong(o,vec4(mix(toi,giua,0.7),0.55)*min(m*0.20,1.0)*0.52*vanh_khi);o=cong(o,vec4(mix(giua,sang,0.45*h+0.2),0.70)*min(f*0.42,0.8)*0.56*vanh_khi);
	// hai vạt khí rủ xuống hai bên
	float vx=abs(abs(p.x)-R*0.90)/(R*0.13),v=(1.0-smoothstep(0.5,1.0,vx))*smoothstep(0.40,0.58,y)*(1.0-smoothstep(0.72,0.97,y+0.12*(min_hat(vec2(p.x/2.0+20.0,3.0))-0.5)*2.0));o=cong(o,vec4(mix(toi,giua,0.6),0.55)*v*(0.45+0.5*min_hat(vec2(p.x/1.4,p.y/9.0)))*0.72*nen_vom);COLOR=cuoi(o)*COLOR.a;
}
