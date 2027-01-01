shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hoa cánh tơ xoay trên đầu cột tơ tím, dưới chân là mây khí và vành hoa văn sáng.
group_uniforms Hinh;
uniform float cao_hoa : hint_range(20.0, 120.0, 1) = 68.0; // Hoa cao
uniform float ban_kinh : hint_range(20.0, 100.0, 1) = 78.0; // Cánh dài
uniform float nghieng_hoa : hint_range(0.3, 1.0, 0.01) = 0.52; // Độ nghiêng hoa
uniform float so_canh : hint_range(3.0, 12.0, 1) = 7.0; // Số cánh
uniform float cot_to : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột tơ
uniform float may_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Mây khí
uniform float hoa_van : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành hoa văn

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.26, 0.30, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.62, 0.52, 0.92); // Màu chính
uniform vec3 sang : source_color = vec3(0.94, 0.88, 1.0); // Màu sáng
uniform vec3 mau_van : source_color = vec3(0.36, 0.72, 1.0); // Màu hoa văn
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.04,0.20,t),tat=1.0-smoothstep(0.76,0.98,t);vec4 o=vec4(0.0);vec2 q=p-vec2(0.0,56.0),d=q/vec2(1.0,0.60);float r=length(d),a=atan(d.y,d.x),n=may(p/13.0+vec2(t*2.0,0.0)),n2=may(p/5.0-vec2(0.0,t*4.0));
	// mây khí quanh chân
	float x=length((q+vec2(0.0,16.0))/vec2(1.0,0.80))/(ban_kinh*1.14)+(0.5-n)*0.75,m=(1.0-smoothstep(0.55,1.0,x))*smoothstep(0.12,0.40,r/ban_kinh+0.15);o=vec4(mix(toi,mix(toi,mau_van,0.45),smoothstep(0.40,0.70,n2)),0.66)*m*(0.35+0.75*n2)*0.72*may_khi*hien*tat;
	// vành hoa văn: hai vòng và các mảnh cong xen kẽ
	float R=ban_kinh*0.76,aa=a+t*0.8,g=PI2/22.0,u=mod(aa,g)/g-0.5,v=exp(-pow((r-R)/1.3,2.0))+0.7*exp(-pow((r-R*0.80)/1.0,2.0));vec2 c=vec2(u*g*R,r-R*0.90);float ho=exp(-pow((length(c-vec2(0.0,1.0))-3.6)/0.9,2.0))*step(-2.0,c.y+c.x)+0.7*exp(-pow((length(c+vec2(3.0,2.0))-1.8)/0.8,2.0));
	float s0=smoothstep(0.0,0.14,t)*tat,sg=smoothstep(0.30,0.66,may(vec2(a*2.0+9.0,t*4.0)))*(0.55+0.45*smoothstep(-0.4,0.8,sin(a)));o=cong(o,vec4(mix(mau_van,vec3(1.0),0.45),0.85)*min(v*0.62+ho,1.0)*min(sg*1.5,1.0)*s0*hoa_van);
	// cột tơ: các đường cong hình thoi lồng nhau
	float yy=clamp((p.y+cao_hoa)/(cao_hoa+58.0),0.0,1.0),ph=sin(yy*3.1416),ct=0.0;for(float i=0.0;i<9.0;i+=1.0){float k=(i+1.0)/9.0,w=30.0*k*mix(pow(max(ph,0.0),0.45),1.0-abs(yy*2.0-1.0),0.30+0.28*sin(t*4.0+i));ct+=(exp(-pow((abs(p.x)-w)/0.75,2.0))+0.10*exp(-pow((abs(p.x)-w)/3.0,2.0)))*(0.35+0.65*k*k);}
	ct=min(ct,1.0)*step(0.001,yy)*step(yy,0.999)*smoothstep(0.0,0.10,yy)*(1.0-smoothstep(0.86,1.0,yy));o=cong(o,vec4(mix(giua,vec3(0.90,0.56,0.84),0.45),0.75)*ct*0.72*cot_to*hien*tat);
	// hoa cánh tơ xoay dần
	vec2 h=(p+vec2(0.0,cao_hoa))/vec2(1.0,nghieng_hoa);float l=length(h),xo=mix(0.25,1.9,smoothstep(0.05,0.85,t)),gg=PI2/so_canh,b=mod(atan(h.y,h.x)-xo*l/ban_kinh-t*2.2+gg*0.5,gg)-gg*0.5,L=ban_kinh*mix(0.62,1.05,ra(t/0.4)),y=l/L,f=0.0;
	// giữ nét tơ dày đều trên màn hình dù hoa nằm nghiêng và cánh xoắn
	float xs=xo*l/ban_kinh;vec2 u_=h/max(l,0.001);float day_net=length(vec2(-u_.y-xs*u_.x,(u_.x-xs*u_.y)/nghieng_hoa));
	for(float i=0.0;i<5.0;i+=1.0){float k=(i+1.0)/5.0,w=gg*0.46*k*sin(clamp(y,0.0,1.0)*3.1416)*(1.0-0.35*y),e=(abs(b)-w)*l/day_net;f+=exp(-e*e/0.45)*(0.35+0.65*k);}
	f=min(f,1.0)*(1.0-smoothstep(0.86,1.0,y))*smoothstep(0.04,0.16,y);o=cong(o,vec4(mix(giua,sang,f*0.75),0.85)*f*hien*tat);o=cong(o,vec4(giua,0.4)*exp(-l*l/900.0)*0.40*hien*tat);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
