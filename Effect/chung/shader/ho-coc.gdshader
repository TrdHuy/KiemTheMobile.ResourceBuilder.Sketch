shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hố sập: lòng hố sẫm chứa hàng cọc gỗ dựng, miệng hố nứt tua tủa, khói bụi nhạt trườn quanh. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 90.0, 1) = 45.0; // Miệng hố rộng
uniform float det : hint_range(0.3, 1.0, 0.01) = 0.6; // Độ dẹt
uniform float coc : hint_range(0.0, 2.0, 0.01) = 1.0; // Cọc gỗ
uniform float vet_nut : hint_range(0.0, 2.0, 0.01) = 1.0; // Vết nứt
uniform float khoi_bui : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói bụi

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.06, 0.02); // Màu lòng hố
uniform vec3 giua : source_color = vec3(0.72, 0.46, 0.12); // Màu gỗ
uniform vec3 sang : source_color = vec3(1.0, 0.94, 0.72); // Màu sáng
uniform vec3 mau_khoi : source_color = vec3(0.74, 0.70, 0.54); // Màu khói
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

float khoi_(vec2 d,float a,float r,float k){return may(vec2(cos(a),sin(a))*(4.0+r*0.020)+vec2(r*0.030-k*2.2,k*0.7));}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,det);float r=length(d),a=atan(d.y,d.x),n2=may(d/3.4),R=ban_kinh*(0.93+0.16*(may(d/11.0+8.0)-0.5)*2.0);vec4 o=vec4(0.0);
	// khói bụi trườn ra, thành từng dải
	float n=mix(khoi_(d,a,r,t),khoi_(d,a,r,t-1.0),t),dai_=smoothstep(0.42,0.72,n),k=smoothstep(R*0.85,R*1.10,r)*(1.0-smoothstep(R*1.35,R*(1.75+0.75*n),r));o=vec4(mau_khoi,0.62)*k*(0.16+0.72*dai_)*0.80*khoi_bui;
	// vết nứt
	float g=PI2/29.0,ii=floor(a/g+0.5),z=o_bam(vec2(mod(ii+29.0,29.0),5.0)),na=abs(a-ii*g+(z-0.5)*0.12+0.05*sin(r*0.35+z*9.0))*r,L=R*(1.10+0.55*z*z),v=(1.0-smoothstep(0.3,2.0*(1.0-r/L)+0.5,na))*(1.0-smoothstep(L*0.9,L,r))*step(R*0.8,r);o=tren(vec4(mix(toi,giua,0.22),1.0)*v*0.86*vet_nut,o);
	o=cong(o,vec4(sang,0.6)*exp(-pow((r-R*1.02)/2.2,2.0))*smoothstep(0.40,0.70,n2)*0.62*vet_nut);
	// lòng hố và cọc
	float m=1.0-smoothstep(-0.8,0.8,r-R+(n2-0.5)*7.0);o=tren(vec4(toi,1.0)*m*0.94,o);
	float x=p.x/4.1,ic=floor(x),fx=x-ic-0.5,b=o_bam(vec2(ic+50.0,2.0)),b2=o_bam(vec2(ic+50.0,9.0)),bao=sqrt(max(1.0-pow(p.x/(R*0.94),2.0),0.0))*R*det,dinh=-bao*(0.62+0.50*b),day_=bao*(0.60+0.36*b2),w=0.30+0.18*b2;
	float c=(1.0-smoothstep(w-0.08,w+0.08,abs(fx+(b-0.5)*0.2)))*smoothstep(dinh-1.0,dinh+3.0,p.y-abs(fx)*5.0)*(1.0-smoothstep(day_-8.0,day_+2.0,p.y))*step(abs(p.x),R*0.94),so=0.45+0.55*o_bam(vec2(floor(p.x*1.6)+90.0,floor(p.y/9.0)+20.0));
	float s2=smoothstep(0.25,-0.32,fx)*(0.45+0.75*b)*so*smoothstep(day_,dinh,p.y+4.0);o=tren(vec4(mix(giua*0.38,mix(giua,sang,s2*0.95),smoothstep(0.08,0.60,s2)),1.0)*c*0.95*coc,o);
	COLOR=cuoi(o)*COLOR.a;
}
