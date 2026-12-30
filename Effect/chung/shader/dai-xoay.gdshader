shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Các dải khí lượn quanh người theo nhiều mặt nghiêng, có hạt cầu chạy theo. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 230.0, 1) = 62.0; // Bán kính
uniform float nghieng : hint_range(0.2, 1.0, 0.01) = 0.6; // Độ nghiêng
uniform float so_dai : hint_range(1.0, 6.0, 1) = 3.0; // Số dải
uniform float lech_mat : hint_range(0.0, 1.6, 0.01) = 0.5; // Lệch mặt phẳng
uniform float be_rong : hint_range(0.02, 0.4, 0.005) = 0.1; // Bề rộng dải
uniform float duoi : hint_range(0.1, 1.0, 0.01) = 0.6; // Độ dài đuôi
uniform float so_vong : hint_range(1.0, 4.0, 1) = 1.0; // Số vòng quay
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 1.0; // Hiện rồi tắt
uniform float vong_nen : hint_range(0.0, 1.5, 0.01) = 0.5; // Vòng nền
uniform float hat_cau : hint_range(0.0, 1.5, 0.01) = 0.0; // Hạt cầu
uniform float co_hat : hint_range(1.0, 10.0, 0.1) = 4.0; // Cỡ hạt cầu
uniform float vet_kiem : hint_range(0.0, 1.5, 0.01) = 0.0; // Vệt kiếm khí
uniform float cao_dai : hint_range(0.0, 120.0, 1) = 0.0; // Dải dâng cao
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.0; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.22, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.62, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.76, 0.95, 1.0); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV); float R=ban_kinh,env=mix(1.0,bien(0.18,0.62),vao_ra); vec4 o=vec4(0.0);
	vec2 q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x);
	float nb=texture(nhieu,vec2(g*0.4775*1.0,r*0.004)+vec2(0.0,sin(t*PI2)*0.03)).r;
	float nen=exp(-pow((r-R*0.86)/(R*0.20),2.0))*(0.6+0.8*nb); o=quang(nen*vong_nen*0.70,toi,giua,sang,0.50);
	for(float i=0.0;i<6.0;i+=1.0){if(i>=so_dai)break;
		vec2 z=bam(i*4.3+hat_giong*3.0+1.0);float ng=(i-(so_dai-1.0)*0.5)*lech_mat,ep=clamp(nghieng*(1.0-0.25*z.x*min(lech_mat,1.0)),0.15,1.0),Ri=R*(1.0-0.10*i*(1.0-0.5*z.y));
		vec2 u=xoay(-ng)*(p+vec2(0.0,cao_dai*(i/max(so_dai-1.0,1.0))*ra(t/0.5)))/vec2(1.0,ep);float ru=length(u),gu=atan(u.y,u.x);
		float s=fract(-gu/PI2+t*so_vong+i/so_dai+z.x*0.12),dd=smoothstep(1.0-duoi,0.86,s)*(1.0-smoothstep(0.86,1.0,s));   // dày nhất ở s = 0,86, nhọn về hai đầu
		float w=be_rong*R*(0.12+0.88*dd),soi=0.62+0.55*texture(nhieu,vec2(gu*0.4775,(ru-Ri)/R*1.7+z.y)).r,b=(ru-Ri)/w;
		float truoc=0.62+0.38*smoothstep(-0.4,0.6,u.y/Ri);   // phần vòng ra trước sáng hơn
		o=tren(lop(exp(-b*b)*dd*soi*truoc*1.05,toi,giua,sang,0.82),o);
		o=tren(net_sang(abs(ru-Ri-w*0.35),0.25,toi,giua,sang,0.75)*dd*dd*truoc,o);
	}
	if(vet_kiem>0.0){for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.9+7.0);float Ri=R*(0.62+0.42*z.x),gg=(i+z.y*0.6)/22.0*PI2+t*PI2/22.0*0.0+t*PI2*so_vong;vec2 c=vec2(cos(gg),sin(gg)*nghieng)*Ri,v=normalize(vec2(-sin(gg),cos(gg)*nghieng));vec2 e=p-c;float dx=dot(e,v),dy=dot(e,vec2(-v.y,v.x)),L=R*0.085*(0.7+0.6*z.y);
		float h=clamp((dx+L)/(2.0*L),0.0,1.0),dn=max(abs(dy)-h*1.5*step(abs(dx),L),max(abs(dx)-L,0.0));if(dn<14.0)o=tren(net_sang(max(dn,0.0),0.35,toi,giua,sang,(0.35+0.65*h)*min(vet_kiem,1.0)),o);}}
	if(hat_cau>0.0){for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*5.9+11.0),z2=bam(i*3.1+2.0);float gg=(i/7.0+z.y*0.12+t*so_vong)*PI2;vec2 c=vec2(cos(gg),sin(gg)*mix(nghieng,1.0,0.5))*R*(0.42+0.55*z.x);float co=co_hat*(0.55+0.75*z2.x),d=length(p-c)/co;
		vec3 mc=mix(giua,mix(toi,vec3(0.62,0.40,0.98),0.75),step(0.5,z2.y));float qg=exp(-d*d*0.16);o=cong(o,vec4(mc*qg*0.62,qg*0.25)*hat_cau);
		float ca=1.0-smoothstep(0.85,1.15,d);o=tren(vec4(mix(mc,vec3(1.0),0.35+0.60*(1.0-smoothstep(0.1,0.75,length((p-c)/co-vec2(0.25,-0.28)))))*ca,ca*0.95)*min(hat_cau,1.0),o);}}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*2.1+5.0),z2=bam(i*4.7+1.0);float gg=(z.x+t*so_vong)*PI2,nh=0.5+0.5*sin(PI2*(t*2.0+z2.x));s+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.5+0.6*z.y),1.0+1.4*z2.y)*nh;}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.6));}
	COLOR=cuoi(o*env)*COLOR.a;
}
