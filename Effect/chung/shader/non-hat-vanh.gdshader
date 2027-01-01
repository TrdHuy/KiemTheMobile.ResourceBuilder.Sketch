shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hạt lửa xanh phun thành phễu từ mặt đất, nở thành đĩa sáng, vành mảnh bắt chéo, rồi còn lại vầng nan quạt phía trên.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 100.0, 1) = 68.0; // Phễu rộng
uniform float so_tia : hint_range(8.0, 50.0, 1) = 26.0; // Số nan
uniform float hat_phun : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt phun
uniform float vanh_cheo : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành chéo
uniform float nan_quat : hint_range(0.0, 2.0, 0.01) = 1.0; // Vầng nan quạt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.32, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(0.08, 0.76, 0.06); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 1.0, 0.60); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float n=min_hat(p/1.5);vec4 o=vec4(0.0);
	// phễu hạt: tâm phun ở dưới
	vec2 q=p-vec2(0.0,18.0),d=q/vec2(1.0,0.50);float r=length(d),a=atan(d.y,d.x),s=ra(t/0.28),R=ban_kinh*(0.55+0.60*s),lo=ban_kinh*0.62*(1.0-smoothstep(0.10,0.24,t)),ph=smoothstep(0.02,0.10,t)*(1.0-smoothstep(0.42,0.60,t));
	float tia=min_hat(vec2(a*13.0+60.0,r/9.0-t*18.0)),h=smoothstep(0.62-0.14*smoothstep(0.14,0.26,t),0.80,tia*0.72+n*0.36)*smoothstep(lo*0.8,lo+3.0,r)*(1.0-smoothstep(R*0.80,R*1.06,r));o=vec4(mix(toi,giua,0.4),0.7)*(1.0-smoothstep(0.30,1.05,r/R))*smoothstep(0.14,0.24,t)*0.60*ph;
	o=cong(o,vec4(mix(giua,sang,smoothstep(0.7,1.0,h)*(1.0-smoothstep(0.24,0.42,t))*0.85),0.90)*h*ph*hat_phun);
	vec2 c=p-vec2(0.0,18.0+ban_kinh*0.56);float g0=length(c);o=cong(o,vec4(giua,0.8)*exp(-g0/(9.0+6.0*s))*1.1*smoothstep(-0.02,0.08,t)*(1.0-smoothstep(0.30,0.46,t)));o=cong(o,vec4(sang,0.95)*exp(-g0*g0/(28.0+50.0*s))*smoothstep(-0.02,0.08,t)*(1.0-smoothstep(0.26,0.40,t)));
	// vầng nan quạt: tia theo góc, đậm phía trên
	vec2 u=p-vec2(0.0,2.0);float l=length(u),b=atan(u.y,u.x),tq=smoothstep(0.40,0.54,t)*(1.0-smoothstep(0.80,0.99,t)),x=smoothstep(0.56,0.80,t),Rq=ban_kinh*(0.56+0.05*t),nan=may(vec2(b*so_tia/6.28*1.6+40.0,2.0+t*2.0)),nn=min_hat(vec2(b*so_tia*0.75+80.0,1.0)),len=ban_kinh*(0.30+0.75*nn);
	float tren_=smoothstep(mix(1.6,0.30,x),mix(-1.2,-0.70,x),sin(b)),e=smoothstep(Rq*0.80,Rq*1.05,l)*exp(-max(l-Rq,0.0)/len*1.6);o=cong(o,vec4(mix(toi,giua,smoothstep(0.34,0.70,nan)),0.82)*e*(0.35+0.85*smoothstep(0.32,0.62,nan))*tren_*tq*nan_quat);
	o=tren(vec4(toi*0.35,0.75)*smoothstep(0.62,0.80,nn)*exp(-pow((l-Rq*1.16)/(ban_kinh*0.17),2.0))*tren_*tq*0.72*nan_quat*smoothstep(-0.1,-0.6,sin(b)),o);
	// vành chéo
	float v=0.0;for(float i=0.0;i<2.0;i+=1.0){vec2 w=xoay(i==0.0?-0.30:0.42)*(p-vec2(i==0.0?6.0:-5.0,-3.0))/vec2(1.0,0.80);float k=(length(w)-ban_kinh*(0.66+0.10*i))/1.3,g=mod(atan(w.y,w.x)*(i==0.0?1.0:-1.0)-t*9.0-i*2.0,PI2)/PI2;v+=(exp(-k*k)+0.18*exp(-k*k/9.0))*(0.18+0.82*g*g);}
	o=cong(o,vec4(mix(giua,sang,0.72),0.85)*min(v,1.0)*0.92*vanh_cheo*smoothstep(0.16,0.28,t)*(1.0-smoothstep(0.62,0.80,t)));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
