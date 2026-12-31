shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cột sáng giáng xuống, vành nan bật trên đất rồi vỡ thành vòng bụi hạt loang rộng.
group_uniforms Hinh;
uniform float nua_rong : hint_range(3.0, 30.0, 0.5) = 9.0; // Cột rộng
uniform float cao : hint_range(30.0, 130.0, 1) = 108.0; // Cột cao
uniform float ban_kinh : hint_range(20.0, 100.0, 1) = 52.0; // Vòng đất rộng
uniform float gon : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng gợn
uniform float nan : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành nan
uniform float bui : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng bụi

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.50, 0.50, 0.08); // Màu đậm
uniform vec3 giua : source_color = vec3(0.76, 0.76, 0.18); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.76); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,38.0),d=p/vec2(1.0,0.66);float r=length(d),a=atan(d.y,d.x);vec4 o=vec4(0.0);
	float n=min_hat(p/1.1),n2=texture(nhieu,p*0.019+vec2(0.0,-t*0.4)).r,cot=smoothstep(0.06,0.13,t)*(1.0-smoothstep(0.34,0.48,t));
	// vòng gợn và quầng đất
	float g=0.0;for(float i=0.0;i<3.0;i+=1.0){float R=ban_kinh*(0.42+0.26*i)*(0.55+0.45*ra(t/0.24)),e=(r-R)/(2.2+0.8*i);g+=exp(-e*e)*(1.0-0.22*i);}
	o=vec4(mix(toi,giua,0.6),0.6)*(1.0-smoothstep(0.55,1.06,r/ban_kinh))*0.46*cot;o=cong(o,vec4(giua,0.7)*min(g*0.72*gon,1.0)*cot);
	// vành nan bật quanh chân
	float sg=texture(nhieu,vec2(a*1.11408,0.2)).r*texture(nhieu,vec2(a*1.75070,0.7)).r*2.2,vn=smoothstep(0.24,0.32,t)*(1.0-smoothstep(0.42,0.56,t)),L=ban_kinh*(0.42+0.40*sg);o=cong(o,vec4(mix(giua,sang,0.6),0.75)*smoothstep(ban_kinh*0.28,ban_kinh*0.42,r)*(1.0-smoothstep(L*0.7,L,r))*(0.15+0.85*sg)*vn*nan*0.62);
	// cột: lõi trắng, thân mờ hai lớp, vành khí trôi lên
	float len_=smoothstep(cao*1.06,cao*0.70,-p.y),day=smoothstep(6.0,-2.0,p.y-5.0*sqrt(max(1.0-p.x*p.x/(nua_rong*nua_rong),0.0))),x=abs(p.x)/nua_rong;
	float loi=(1.0-smoothstep(0.82,1.08,x))*(0.62+0.38*x*x),mo=exp(-pow(p.x/(nua_rong*2.1),2.0)*1.1);o=cong(o,vec4(giua,0.55)*mo*0.55*len_*day*cot);o=tren(vec4(mix(giua,sang,0.55+0.45*smoothstep(20.0,-50.0,p.y)*0.6+0.4*x*x),0.88)*loi*len_*day*cot*0.88,o);
	vec2 h=(p+vec2(0.0,18.0+58.0*ra((t-0.22)/0.24)))/vec2(1.0,0.62);float vh=(1.0-smoothstep(0.86,1.02,length(h)/(ban_kinh*0.60)))*(0.45+0.55*smoothstep(0.55,0.95,length(h)/(ban_kinh*0.60)))*smoothstep(0.22,0.29,t)*(1.0-smoothstep(0.36,0.50,t));o=cong(o,vec4(giua,0.65)*vh*0.62);
	// vòng bụi hạt: dày ở vành, dâng lên thành hai mảng rồi loang
	float s=clamp((t-0.38)/0.58,0.0,1.0);if(t>0.36){float Rb=ban_kinh*(0.40+0.42*ra(s)),e=(r-Rb)/(ban_kinh*(0.20+0.24*s)),v=exp(-e*e*(e<0.0?2.6:1.0));vec2 u=vec2(abs(p.x)-ban_kinh*(0.30+0.26*s),(p.y+ban_kinh*(0.36+0.26*s))*0.62);float m=exp(-dot(u,u)/pow(ban_kinh*(0.38+0.16*s),2.0))*smoothstep(0.52,0.80,r/Rb),k=max(v*0.80,m*1.05)*smoothstep(0.0,0.10,s)*(1.0-smoothstep(0.62,1.0,s))*bui;
		float hat=smoothstep(0.40-0.26*k,0.62-0.20*k,n*0.75+n2*0.25);o=cong(o,vec4(mix(mix(toi,giua,0.75),sang,smoothstep(0.62,0.95,k)*(1.0-s)*0.9),0.72)*k*(0.38+0.62*hat)*0.80);}
	vec2 c=(p-vec2(0.0,-2.0))/vec2(1.0,0.72);float dau=exp(-pow((length(c)-9.0)/3.4,2.0))*(0.6+0.4*smoothstep(-4.0,6.0,c.y))*(1.0-smoothstep(0.06,0.14,t))*smoothstep(0.0,0.03,t);o=cong(o,vec4(sang,0.85)*dau);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
