shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đốm lửa nở thành vòng cục lửa, giữa rỗng, tơ lửa mờ bao ngoài; vòng lan rộng rồi vỡ thành tàn.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 68.0; // Bán kính vòng lúc rộng nhất
uniform float so_cuc : hint_range(4.0, 24.0, 1) = 13.0; // Số cục lửa
uniform float co_cuc : hint_range(2.0, 20.0, 0.1) = 7.0; // Cỡ cục lửa
uniform float duoi_cuc : hint_range(0.0, 3.0, 0.01) = 1.4; // Đuôi cục lửa
uniform float to_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ lửa
uniform float dia_mo : hint_range(0.0, 2.0, 0.01) = 1.0; // Vầng khí mờ
uniform float hat_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt sáng
uniform float tan_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.70, 0.20, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.54, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.94, 0.70); // Màu sáng
uniform vec3 mau_khi : source_color = vec3(0.80, 0.84, 0.74); // Màu vầng khí
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float r=length(p),g=atan(p.y,p.x),R=ban_kinh;vec4 o=vec4(0.0);
	float no=1.0-pow(1.0-clamp(t/0.95,0.0,1.0),1.75),rv=R*mix(0.10,1.0,no);   // bán kính vòng cục lửa
	// vầng khí mờ dẹt, lan nhanh hơn vòng lửa
	float kh=muot(0.10,0.25,t)*(1.0-muot(0.48,0.74,t))*dia_mo;if(kh>0.0){vec2 k=vec2(1.32,0.94)*rv*1.12+4.0;float e=length((p-vec2(0.0,3.0))/k),a=(1.0-smoothstep(0.95,1.0,e))*(0.10+0.24*smoothstep(0.45,1.0,e))*kh;o=vec4(mau_khi*a,a*0.8);}
	// tơ lửa: sợi mảnh cuộn, mép xé thành lưỡi, mờ dần ra ngoài
	float x=r/(rv*1.12+20.0*muot(0.0,0.2,t)+3.0),q=g/PI2,n0=texture(nhieu,vec2(q*4.0+0.13,x*0.22-t*0.35)).r,n1=texture(nhieu,vec2(q*7.0+(n0-0.5)*0.55,x*0.45-t*0.55)).r,n2=texture(nhieu,vec2(q*13.0+(n0-0.5)*0.9,x*0.7-t*0.7+0.4)).r;
	float soi=pow(1.0-abs(n1*2.0-1.0),5.0)*0.65+pow(1.0-abs(n2*2.0-1.0),6.0)*0.55,mep=1.0-smoothstep(0.50+0.55*n0,0.80+0.75*n0,x),ruot=smoothstep(0.22,0.62,x+0.35*(1.0-muot(0.0,0.16,t)));
	float ta=(0.22*(0.5+n0)+soi)*mep*ruot*muot(-0.03,0.05,t)*(1.0-muot(0.55,0.95,t))*to_lua;ta=clamp(ta,0.0,1.0);float nong=clamp(1.25-x,0.0,1.0)*(1.0-0.45*muot(0.2,0.7,t));o=tren(vec4(mix(toi,giua,nong)*ta*0.66,ta*0.42),o);
	// đốm lửa đầu tiên
	float m=1.0-muot(0.03,0.14,t),q0=exp(-r*r/(90.0+700.0*t))*m;o=tren(quang(min(q0*1.1,1.0),toi,giua,sang,0.95),o);
	// quầng ấm dọc vòng
	float hien=muot(0.05,0.24,t)*(1.0-muot(0.58,0.90,t)),qv=exp(-pow((r-rv*0.88)/(R*0.20),2.0))*hien;o=tren(quang(qv*0.62,toi,giua,sang,0.55),o);
	// cục lửa: đầu tròn phía ngoài, đuôi thuôn vào tâm, mỗi cục to nhỏ khác nhau
	float cl=0.0,tl=0.0;for(float i=0.0;i<24.0;i+=1.0){if(i>=so_cuc)break;vec2 z=bam(i*3.3+hat_giong),z2=bam(i*5.9+3.0);float gg=(i+0.35*(z.x-0.5))/so_cuc*PI2+0.12;vec2 u=vec2(cos(gg),sin(gg)*0.97),n=vec2(-u.y,u.x),d=p-u*rv*(0.96+0.10*z.y);
		float a=dot(d,u),b=dot(d,n)+(texture(nhieu,d*0.02+vec2(z.x,-t)).r-0.5)*4.0,tan_=muot(0.54+0.16*z2.x,0.80+0.14*z2.x,t),co_=co_cuc*(0.75+0.5*z2.y)*(1.0-0.55*tan_),L=a<0.0?1.0+duoi_cuc*1.5:1.05;
		float e=length(vec2(a/L,b*(a<0.0?1.0+min(-a/(co_*5.0),0.8):1.0)))/co_;cl+=exp(-e*e*1.35)*(1.0-tan_*0.55);
		float s=t+z.x;vec2 v=d+u*(6.0+7.0*z.y)-n*(z2.x-0.5)*8.0;tl+=dom(v,1.3+1.2*z.y)*(0.5+0.5*sin(s*31.0))*0.6;}
	cl=min(cl,1.0)*muot(0.17,0.36,t)*(1.0-muot(0.80,0.98,t));o=tren(quang(min(cl*1.25,1.0),toi,giua,sang,0.98),o);float tr=smoothstep(0.50,0.92,cl);o=cong(o,vec4(vec3(1.0,0.99,0.90)*tr,tr)*0.8);
	// hạt sáng trắng lấp lánh trên vòng lúc mới nở
	float hs=0.0,hv=muot(0.03,0.09,t)*(1.0-muot(0.42,0.62,t));if(hv>0.0)for(float i=0.0;i<70.0;i+=1.0){vec2 z=bam(i*2.1+hat_giong+8.0),z2=bam(i*4.3+floor(t*15.0)*3.0);vec2 c=vec2(cos(z.x*PI2),sin(z.x*PI2))*(rv+3.0)*(0.66+0.42*z.y);hs+=dom(p-c,1.3+1.6*z2.x)*step(0.35,z2.y);}
	hs=min(hs*hat_sang,1.0)*hv;o=cong(o,vec4(vec3(1.0,0.99,0.88)*hs,hs*0.9));
	// tàn lửa: từng cụm nhỏ văng tiếp ra ngoài rồi tắt lần lượt
	float ta2=0.0,tn=0.0;if(t>0.40)for(float i=0.0;i<84.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+15.0),z2=bam(i*6.7+5.0);float gg=(floor(z.x*so_cuc)+0.5+(z2.x-0.5)*0.7)/so_cuc*PI2+0.12,s=clamp((t-0.42)/0.58,0.0,1.0),song=1.0-muot(0.74+0.34*z2.y,0.84+0.34*z2.y,s);
		vec2 d=p-vec2(cos(gg),sin(gg))*(rv*(0.72+0.50*z.y)+15.0*s)-vec2(0.0,5.0*s*s);float nh=0.55+0.45*sin(t*44.0+i*2.3);ta2+=1.25*dom(d,1.1+1.2*z2.x*z2.x)*nh*song;tn+=exp(-dot(d,d)/26.0)*0.30*song*step(0.55,z2.x);}
	float hd=muot(0.42,0.56,t);ta2=min(ta2*tan_lua,1.0)*hd;tn=min(tn*tan_lua,1.0)*hd;o=tren(vec4(giua*tn,tn*0.6),o);o=cong(o,vec4(mix(giua,sang,0.35+0.5*ta2)*ta2,ta2*0.85));
	COLOR=cuoi(net_chung(o,1.0,1.0,0.0))*COLOR.a;
}
