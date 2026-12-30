shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòng năng lượng có tia sét tỏa từ tâm, có thể bóp thành bầu dục. "Vụn sáng" cho lúc nổ tan.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 140.0, 1) = 46.0; // Bán kính
uniform float rong_ngang : hint_range(0.4, 1.5, 0.01) = 1.0; // Tỉ lệ ngang
uniform float vong_ngoai : hint_range(0.0, 1.5, 0.01) = 1.0; // Vòng lan ngoài
uniform float ruot : hint_range(0.0, 1.5, 0.01) = 0.5; // Ruột vòng
uniform float tia_set : hint_range(0.0, 1.5, 0.01) = 1.0; // Tia sét
uniform float so_tia : hint_range(3.0, 12.0, 1) = 8.0; // Số tia
uniform float chop : hint_range(0.0, 2.0, 0.01) = 0.6; // Chớp ở tâm
uniform float khi_cuon : hint_range(0.0, 1.5, 0.01) = 0.0; // Khí cuộn quanh
uniform float vun : hint_range(0.0, 2.0, 0.01) = 0.0; // Vụn sáng
uniform float nhanh : hint_range(0.1, 0.8, 0.01) = 0.3; // Nở nhanh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.16, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.16, 0.50, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(0.78, 0.94, 1.0); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV)/vec2(rong_ngang,1.0); float r=length(p),g=atan(p.y,p.x),no=ra(t/nhanh),R=ban_kinh*(0.45+0.55*no)+t*ban_kinh*0.06,env=bien(0.10,0.55); vec4 o=vec4(0.0);
	float n=texture(nhieu,p*0.007+vec2(hat_giong,t*0.5)).r;
	// vòng lan ngoài: dải mềm hai tầng
	float R2=R*(1.12+0.55*ra(t/0.7)),d2=(r-R2)/(ban_kinh*0.17); o=quang(exp(-d2*d2)*vong_ngoai*0.72*(1.0-muot(0.45,0.95,t)),toi*0.85,mix(toi,giua,0.55),giua,0.55);
	// ruột trong suốt, rìa đậm dần
	float x=r/R,tr=1.0-smoothstep(0.96,1.03,x); o=tren(vec4(tong(0.12+0.40*pow(min(x,1.0),3.0)+0.35*(n-0.3),toi,giua,sang),0.80)*tr*(0.16+0.42*pow(min(x,1.0),4.0))*ruot,o);
	if(khi_cuon>0.0){float s=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 z=bam(i*5.7+hat_giong);float gg=g+t*4.0*(z.x>0.5?1.0:-1.0)+z.y*PI2,rr=R*(0.98+0.13*sin(gg*2.0+i*2.1)),b=(r-rr)/(ban_kinh*0.075);s=max(s,exp(-b*b)*smoothstep(-0.35,0.75,cos(gg)));}
		o=tren(lop(s*(0.65+0.6*n)*khi_cuon,toi,giua,sang,0.75),o);}
	o=tren(net_sang(abs(r-R),ban_kinh*0.028+0.4,toi,giua,sang,1.0),o);
	// tia sét tỏa từ tâm, đổi hình vài lần
	float pha=floor(t*8.0),d=99.0; for(float i=0.0;i<12.0;i+=1.0){if(i>=so_tia)break;vec2 z=bam(i*2.7+pha*3.1+hat_giong*5.0);float gg=(i+z.x*0.7)/so_tia*PI2;vec2 u=vec2(cos(gg),sin(gg));vec2 b=u*R*(0.80+0.17*z.y);d=min(d,tia_set_d(p,vec2(0.0),b,i+pha*5.0,8.0));
		d=min(d,tia_set_d(p,b*0.55,b*0.80+vec2(-u.y,u.x)*R*(z.x-0.5)*0.75,i+pha*2.0+20.0,5.0)+0.4);}
	o=tren(net_sang(d,0.95,toi,giua,sang,1.0)*min(tia_set,1.0),o);
	float tia=pow(texture(nhieu,vec2(g*0.4775*2.0,0.21+hat_giong)).g,2.6)*2.0*exp(-r/(ban_kinh*0.42)),ch=(exp(-r*r/(ban_kinh*ban_kinh*0.10))+tia)*chop*(1.0-muot(0.10,0.55,t));
	ch=min(ch,1.0);o=tren(vec4(mix(giua,vec3(1.0),0.78)*ch,ch*0.72),o);
	if(vun>0.0){float s=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong*9.0),z2=bam(i*1.9+3.0);float gg=z.x*PI2;s+=dom(p-vec2(cos(gg),sin(gg))*R*(0.25+0.95*z.y)*(0.7+0.45*t),0.9+1.3*z2.x)*step(z2.y*0.35,t);}
		s=min(s*vun,1.0)*(1.0-muot(0.6,1.0,t));o=cong(o,vec4(mix(giua,sang,0.6)*s,s*0.6));}
	COLOR=cuoi(o*env)*COLOR.a;
}
