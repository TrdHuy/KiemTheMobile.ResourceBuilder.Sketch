shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Trận hút tinh khí: mây độc lan trên đất, xoáy sáng cuộn vào tâm, sợi khí dựng lên, sao nhỏ tụ về đỉnh rồi lóe.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 130.0, 1) = 92.0; // Bán kính mây
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.62; // Độ nghiêng
uniform float may : hint_range(0.0, 1.5, 0.01) = 1.0; // Mây độc
uniform float xoay_sang : hint_range(0.0, 1.5, 0.01) = 1.0; // Xoáy sáng
uniform float cao_soi : hint_range(20.0, 180.0, 1) = 100.0; // Chiều cao sợi khí
uniform float soi : hint_range(0.0, 1.5, 0.01) = 1.0; // Sợi khí
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao tụ về đỉnh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.05, 0.26, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(0.26, 0.78, 0.24); // Màu chính
uniform vec3 sang : source_color = vec3(0.88, 1.0, 0.72); // Màu sáng
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float R=ban_kinh*(0.55+0.45*ra(t/0.7)),r=length(d),g=atan(d.y,d.x)/PI2,env=bien(0.14,0.70);vec4 o=vec4(0.0);
	float am=0.0,sg=0.0,n=texture(nhieu,d*0.012+vec2(0.2,t*0.10)).r*0.6+texture(nhieu,d*0.028-vec2(t*0.12,0.1)).r*0.4;vec2 nh=vec2(texture(nhieu,d*0.009).r,texture(nhieu,d*0.009+0.4).r)-0.5;
	for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*7.3+hat_giong);float gg=i*2.39996+t*0.5,xa=(0.42+0.40*z.y)*R,co_=R*(0.31+0.15*z.x);vec2 e=(d-vec2(cos(gg),sin(gg))*xa+nh*co_*0.9)/co_;float v=exp(-dot(e,e)*1.8);am+=v;sg+=v*clamp(0.5-dot(e,normalize(vec2(-0.4,0.7)))*0.5,0.0,1.0);}
	float a=(1.0-exp(-am*1.2*(0.35+1.1*n)))*may*0.78,s0=clamp(sg/max(am,0.3)+(n-0.5)*0.5,0.0,1.0);a=min(a,0.85);o=vec4(mix(mix(toi,giua,smoothstep(0.1,0.7,s0)*0.75),sang,smoothstep(0.65,1.0,s0)*0.35)*a,a*0.9);
	for(float i=0.0;i<7.0;i+=1.0){float x=r/(R*0.66),s=fract(g+log(max(x,0.03))*0.42-t*1.4+i/7.0),b=(s-0.5)*max(x,0.1)*7.0,e=exp(-b*b*16.0)*smoothstep(0.05,0.30,x)*(1.0-smoothstep(0.75,1.0,x));o=tren(mem(e*xoay_sang*1.05,toi,mix(giua,sang,0.35),sang,0.72),o);}
	float hs=clamp(-p.y/cao_soi,0.0,1.0),dung=smoothstep(14.0,-8.0,p.y)*(1.0-smoothstep(0.55,1.0,-p.y/cao_soi));
	if(soi>0.0){float v=0.0,q=0.0;for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong+1.0);float x=(fract(i*0.618)*2.0-1.0)*R*0.24*(1.0+0.35*sin(hs*3.0+z.x*6.0)),dx=abs(p.x-x),k=exp(-pow((hs-fract(z.y+t*1.5))*2.2,2.0));v+=(1.0-smoothstep(0.3,1.2,dx))*k;q+=exp(-dx*dx*0.06)*k;}o=tren(mem(min(q,1.3)*0.75*soi*dung,toi,giua,sang,0.65),o);v=min(v,1.0)*soi*dung;v=min(v,1.0);o=tren(vec4(mix(giua,sang,0.35)*v,v*0.75),o);}
	if(sao>0.0){vec2 D=vec2(0.0,-cao_soi*0.62);float s=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*6.1+hat_giong+3.0);float gg=i*2.39996,k=muot(0.10+0.2*z.x,0.75,t);vec2 c=mix(D+vec2(cos(gg),sin(gg)*0.8)*R*(0.35+0.45*z.y),D,k*k),e=abs(p-c);s+=(exp(-dot(e,e)*0.4)+0.6*exp(-e.x*1.1-e.y*0.3)+0.6*exp(-e.y*1.1-e.x*0.3))*(1.0-muot(0.72,0.80,t));}
		vec2 e=abs(p-D);float l=muot(0.58,0.74,t)*(1.0-muot(0.80,0.96,t)),L=R*0.24;s+=(exp(-dot(e,e)/(L*L*0.12))+0.9*exp(-e.x*0.7-e.y/L*2.0)+0.9*exp(-e.y*0.7-e.x/L*2.0))*l;s=min(s*sao,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.6)*s,s*0.84),o);}
	COLOR=cuoi(o*env)*COLOR.a;
}
