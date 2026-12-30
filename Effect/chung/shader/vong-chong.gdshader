shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Các vòng khí xếp chồng quanh người, dâng lên hoặc rơi xuống, có gợn sóng trên đất và cánh gió xoáy lúc cuối. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 110.0, 1) = 46.0; // Bán kính
uniform float nghieng : hint_range(0.2, 1.0, 0.01) = 0.45; // Độ nghiêng
uniform float so_tang : hint_range(0.0, 7.0, 1) = 4.0; // Số vòng
uniform float cao_tang : hint_range(0.0, 200.0, 1) = 90.0; // Chiều cao chồng
uniform float no_tang : hint_range(0.2, 2.5, 0.01) = 1.0; // Vòng trên rộng gấp
uniform float nga_tang : hint_range(0.0, 0.8, 0.01) = 0.12; // Vòng ngả nghiêng
uniform float roi_xuong : hint_range(0.0, 1.0, 1) = 0.0; // Rơi xuống
uniform float day_vong : hint_range(0.4, 4.0, 0.1) = 1.4; // Vòng dày
uniform float song_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Gợn sóng đất
uniform float rong_song : hint_range(0.6, 2.4, 0.01) = 1.4; // Gợn sóng rộng
uniform float cot_sang : hint_range(0.0, 1.5, 0.01) = 0.6; // Cột sáng
uniform float canh_gio : hint_range(0.0, 1.5, 0.01) = 0.0; // Cánh gió xoáy
uniform float sao : hint_range(0.0, 2.0, 0.01) = 0.8; // Sao lấp lánh
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 1.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.66, 0.42, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(1.00, 0.82, 0.24); // Màu chính
uniform vec3 sang : source_color = vec3(1.00, 0.98, 0.82); // Màu sáng
uniform vec3 mau_dat : source_color = vec3(1.00, 0.82, 0.24); // Màu gợn sóng
group_uniforms;

// sao bốn cánh: lõi tròn và hai vệt chéo nhau
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.85*exp(-e.x*1.5-e.y*0.20)+0.85*exp(-e.y*1.5-e.x*0.20);}
void fragment(){
	vec2 p=diem(UV);float env=mix(1.0,bien(0.08,0.70),vao_ra),R=ban_kinh;vec4 o=vec4(0.0),truoc=vec4(0.0);
	vec2 q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x),n=texture(nhieu,vec2(g*0.4775+t,r*0.006)).r;
	vec3 d0=mau_dat*0.40,d2=mix(mau_dat,vec3(1.0),0.62);
	if(song_dat>0.0){float Rs=R*rong_song,nen=1.0-smoothstep(Rs*0.35,Rs*1.02,r);o=quang(nen*(0.40+0.4*n)*song_dat,d0,mau_dat,d2,0.42);
		for(float i=0.0;i<4.0;i+=1.0){float v=mix(fract(t+i*0.25),clamp((t-0.04-i*0.13)/0.62,0.0,1.0),vao_ra),b=(r-Rs*mix(0.22,1.0,ra(v)))/(R*0.055);o=tren(lop(exp(-b*b)*sin(v*3.1416)*(0.55+0.8*n)*song_dat,d0,mau_dat,d2,0.86),o);}}
	if(cot_sang>0.0){float H=max(cao_tang,30.0)*1.15*mix(1.0,ra((t-0.05)/0.35),vao_ra),x=p.x/(R*0.80),h=(sqrt(max(0.0,1.0-x*x))*R*0.8*nghieng-p.y)/max(H,1.0),van=texture(nhieu,vec2(p.x*0.021,0.3+t)).r;
		float e=(1.0-smoothstep(0.80,1.02,abs(x)))*smoothstep(-0.01,0.04,h)*pow(max(1.0-h,0.0),1.2)*(0.45+0.9*smoothstep(0.35,0.70,van));o=tren(quang(e*cot_sang,toi,giua,sang,0.62),o);}
	for(float i=0.0;i<7.0;i+=1.0){if(i>=so_tang)break;
		float x=(i+0.4)/max(so_tang,1.0),k=mix(1.0,clamp((t-0.04-(roi_xuong>0.5?i:so_tang-i)*0.035)/0.40,0.0,1.0),vao_ra),cao=cao_tang*(roi_xuong>0.5?mix(1.15,x,k*k):x*ra(k)),Ri=R*mix(1.0,no_tang,x)*mix(0.55,1.0,ra(k));vec2 z=bam(i*3.3+hat_giong);
		vec2 w=xoay((z.x-0.5)*2.0*nga_tang+nga_tang*0.4*sin(PI2*(t+z.y)))*(p+vec2(0.0,cao))/vec2(1.0,nghieng);float rw=length(w),gw=atan(w.y,w.x),s=fract(-gw/PI2+t*(1.0+mod(i,2.0))+z.y),dd=smoothstep(0.0,0.84,s)*(1.0-smoothstep(0.88,1.0,s)),b=(rw-Ri)/(day_vong*(0.9+1.9*dd));
		vec4 v=lop(exp(-b*b)*(0.52+0.75*dd),toi,giua,sang,0.92);v=tren(v,vec4(giua,0.4)*exp(-abs(rw-Ri)/7.0)*0.22);v*=muot(0.0,0.15,k);if(w.y<0.0)o=tren(v*0.62,o);else truoc=tren(v,truoc);}
	if(canh_gio>0.0){vec2 e=(p+vec2(0.0,cao_tang*0.45))/vec2(1.0,0.72);float Rc=R*2.2*mix(1.0,ra((t-0.40)/0.35),vao_ra),re=length(e),ge=atan(e.y,e.x),x=re/max(Rc,1.0);
		for(float i=0.0;i<6.0;i+=1.0){float a=mod(ge-(i/6.0*PI2+1.9*x+t*PI2)+3.1416,PI2)-3.1416,d=abs(a)*re*0.62,w=2.6*smoothstep(0.10,0.45,x)*(1.0-smoothstep(0.55,1.0,x));truoc=tren(net_sang(max(d-w,0.0),0.4,toi,giua,sang,1.0)*step(0.08,w)*min(canh_gio,1.0)*mix(1.0,muot(0.40,0.55,t),vao_ra),truoc);}}
	o=tren(truoc,o);
	if(sao>0.0){float s=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+1.0),z2=bam(i*2.3+6.0);float k=fract(z.x+t),gg=z2.x*PI2;s+=sao4(p-vec2(cos(gg)*R*(0.4+0.75*z.y),sin(gg)*R*nghieng*0.8-k*max(cao_tang,30.0)*1.1),0.8+0.9*z2.y)*sin(k*3.1416);}
		s=min(s*sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.7));}
	COLOR=cuoi(o*env)*COLOR.a;
}
