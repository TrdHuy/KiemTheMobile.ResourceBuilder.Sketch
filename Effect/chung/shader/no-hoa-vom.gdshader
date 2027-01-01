shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chớp lam nhiều tia, ba lưỡi cong hồng quét qua, xòe thành vòng cánh hoa rồi thành vòm khí có vành bụi lan trên đất.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 95.0, 1) = 84.0; // Vành rộng
uniform float chop_dau : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp đầu
uniform float luoi_cong : hint_range(0.0, 2.0, 0.01) = 1.0; // Lưỡi cong
uniform float canh_hoa : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh hoa
uniform float vom_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòm khí

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.16, 0.12, 0.84); // Màu đậm
uniform vec3 giua : source_color = vec3(0.36, 0.34, 1.0); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 0.96, 1.0); // Màu sáng
uniform vec3 mau_hong : source_color = vec3(0.92, 0.36, 0.84); // Màu hồng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),R=ban_kinh,n=may(p/6.0),h=min_hat(p/1.4+t*4.0);vec4 o=vec4(0.0);
	float c1=1.0-smoothstep(0.18,0.34,t),t1=min_hat(vec2(abs(a)*6.0+30.0,r/22.0-t*3.0)),L=R*mix(1.0,0.45,smoothstep(0.0,0.24,t));o=vec4(mix(toi,giua,t1),0.8)*smoothstep(0.56,0.80,t1)*exp(-r/(L*0.42))*1.2*c1*chop_dau;float cu=smoothstep(0.50,0.72,n+0.45*exp(-r*r/(R*R*0.05)))*exp(-r*r/(R*R*0.07));o=cong(o,vec4(mix(giua,sang,smoothstep(0.6,0.85,n)),0.9)*cu*c1*chop_dau);
	float c2=1.0-smoothstep(0.34,0.46,t);o=cong(o,vec4(mix(giua,sang,0.9),0.95)*exp(-r*r/60.0)*c2*chop_dau);o=cong(o,vec4(toi,0.6)*exp(-pow((r-17.0)/6.0,2.0))*0.7*smoothstep(0.22,0.32,t)*(1.0-smoothstep(0.42,0.50,t)));
	// ba lưỡi cong
	float f=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 q=xoay(-(i*1.35-1.9+t*7.0))*p;q-=vec2(R*0.40,0.0);float Rr=R*0.44,l=length(q),b=atan(q.y,q.x),x=clamp((b+2.9)/3.9,0.0,1.0),w=4.8*sin(x*3.1416);f+=(1.0-smoothstep(w*0.55,w+0.5,abs(l-Rr+w*0.5)))*step(0.001,x)*step(x,0.999)*(i<1.0?1.0:0.85);}o=cong(o,vec4(mix(mau_hong,sang,0.45),0.86)*min(f,1.0)*0.92*smoothstep(0.08,0.14,t)*(1.0-smoothstep(0.24,0.33,t))*luoi_cong);
	// vòng cánh hoa
	float s=ra((t-0.38)/0.14),g=PI2/20.0,b=(mod(a+g*0.5,g)-g*0.5),y=(r-R*0.21)/(R*0.46*s+0.5),cw=0.10*pow(max(1.0-y,0.0),0.4)*r+0.4,cn=(1.0-smoothstep(0.35,1.0,abs(b*r)/cw))*smoothstep(0.0,0.08,y)*(1.0-smoothstep(0.55,1.0,y));o=cong(o,vec4(mix(mau_hong,sang,0.42*(1.0-y)),0.88)*cn*smoothstep(0.38,0.43,t)*(1.0-smoothstep(0.50,0.58,t))*canh_hoa);
	// vòm khí và vành bụi
	float e=smoothstep(0.50,0.58,t)*(1.0-smoothstep(0.80,0.98,t)),k=ra((t-0.50)/0.38);vec2 d=(p-vec2(0.0,16.0))/vec2(1.0,0.60);float rd=length(d)+(n-0.5)*5.0,Rv=R*(0.44+0.50*k),v=exp(-pow((rd-Rv)/(3.0+5.0*k),2.0));o=cong(o,vec4(mix(toi,mau_hong,smoothstep(0.40,0.66,h)),0.85)*v*(0.45+0.70*h)*e*vom_khi);
	vec2 m=(p+vec2(0.0,2.0))/vec2(1.0,0.66);float rm=length(m),Rm=R*(0.28+0.22*k),nn=min_hat(p/1.5+vec2(0.0,t*7.0));o=cong(o,vec4(mix(toi,giua,smoothstep(0.42,0.75,nn)),0.80)*(1.0-smoothstep(0.80,1.05,rm/Rm+(n-0.5)*0.22))*(0.50+0.55*nn)*0.95*e*vom_khi);o=cong(o,vec4(mix(mau_hong,sang,0.4),0.85)*exp(-pow((rm-Rm)/1.2,2.0))*(0.25+0.75*smoothstep(-0.2,0.8,m.y/Rm))*e*(1.0-0.6*k)*vom_khi);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
