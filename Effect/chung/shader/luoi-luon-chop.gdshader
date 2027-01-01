shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Lưỡi khí lượn quanh người, vành nan bật ra rồi chớp sáng ngang, vòng lửa giữ dưới chân.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 90.0, 1) = 58.0; // Lưỡi lượn xa
uniform float luoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Lưỡi khí
uniform float vanh_nan : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành nan
uniform float chop_ngang : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp ngang
uniform float vong_chan : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng lửa chân
uniform float co_vong : hint_range(15.0, 70.0, 1) = 33.0; // Vòng chân rộng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.60, 0.62, 0.16); // Màu khí mờ
uniform vec3 giua : source_color = vec3(0.98, 0.76, 0.10); // Màu vòng lửa
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.72); // Màu sáng
uniform vec3 mau_nan : source_color = vec3(0.66, 0.92, 0.30); // Màu nan
group_uniforms;

void fragment(){
	vec2 p=diem(UV),q=p+vec2(0.0,10.0),d=(p-vec2(0.0,36.0))/vec2(1.0,0.60);float hien=smoothstep(0.0,0.08,t),tat=1.0-smoothstep(0.80,0.97,t),r=length(q),a=atan(q.y,q.x),rd=length(d),ad=atan(d.y,d.x);vec4 o=vec4(0.0);
	float n1=texture(nhieu,p*0.018).r,n2=texture(nhieu,vec2(ad*0.4775+t*0.8,rd*0.022)).r;
	// đĩa khí loang quanh chân
	float Rk=co_vong*(1.1+0.62*ra((t-0.18)/0.36)),kd=(1.0-smoothstep(0.88,1.0,rd/Rk))*(0.40+0.45*n1)*smoothstep(0.18,0.30,t)*tat;o=vec4(toi,0.72)*kd*0.72*vong_chan;
	// vòng lửa chân: mép sần, sáng ở vành
	float e=(rd-co_vong)/(3.6+6.5*n2),k=exp(-e*e)*(0.55+0.65*n2);o=tren(vec4(mix(giua*0.86,sang,smoothstep(0.70,1.10,k)*0.65),0.86)*min(k*1.05,1.0)*hien*tat*vong_chan,o);
	float ld=smoothstep(0.42,0.68,n2)*exp(-pow((rd-co_vong-7.0)/7.0,2.0))*smoothstep(8.0,-16.0,d.y);o=cong(o,vec4(giua,0.55)*ld*0.62*hien*tat*vong_chan);
	// quả cầu khí và chớp ngang
	float no=smoothstep(0.42,0.54,t)*tat,Rc=ban_kinh*(0.62+0.30*ra((t-0.42)/0.4)),cau=(1.0-smoothstep(0.80,1.12,r/Rc+(0.5-n1)*0.22))*(0.32+0.42*smoothstep(0.66,0.98,r/Rc)*(1.0-smoothstep(0.98,1.06,r/Rc)));o=cong(o,vec4(toi*1.1,0.70)*cau*0.72*no*chop_ngang);
	float sg=texture(nhieu,vec2(a*1.11408,0.31)).r*texture(nhieu,vec2(a*1.75070,0.67)).r*2.2,l=exp(-r/(7.0+9.0*sg+4.0*no))*2.0*(1.0-smoothstep(ban_kinh*0.45,ban_kinh*0.95,r)),lo=smoothstep(0.42,0.56,t)*(1.0-smoothstep(0.70,0.90,t));o=cong(o,vec4(mix(toi*1.3,sang,smoothstep(0.25,0.9,l)),0.90)*min(l,1.0)*lo*chop_ngang);
	o=cong(o,vec4(vec3(0.92,0.94,1.0),0.8)*exp(-abs(q.y)*0.62)*exp(-pow(q.x/(ban_kinh*0.80),2.0))*0.85*lo*chop_ngang);
	// vành nan: từng chùm nhọn quanh vòng
	float vn=smoothstep(0.20,0.30,t)*(1.0-smoothstep(0.46,0.56,t)),Rn=ban_kinh*0.60,x=(r-Rn)/(ban_kinh*0.62*sg+2.0),na=smoothstep(-0.05,0.10,x)*(1.0-smoothstep(0.30,1.0,x))*smoothstep(0.20,0.55,sg);o=cong(o,vec4(mix(mau_nan,sang,0.35),0.78)*na*vn*vanh_nan*0.92);
	float vm=exp(-pow((r-ban_kinh*(0.42+0.20*smoothstep(0.0,0.3,t)))/2.6,2.0))*(1.0-smoothstep(0.24,0.40,t))*hien;o=cong(o,vec4(vec3(0.62,0.58,0.52),0.6)*vm*0.72*vanh_nan);
	// lưỡi khí cong lượn quanh
	float w=0.0;for(float i=0.0;i<6.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong);float g=i/6.0*PI2+t*4.4,R=ban_kinh*(0.94+0.12*z.x);vec2 c=vec2(cos(g),sin(g))*ban_kinh*0.18;float u=mod(atan(p.y-c.y,p.x-c.x)-g,PI2)/PI2*2.7,h=(length((p-c)/vec2(0.96,1.05))-R+7.0*u)/(0.7+3.6*u*(1.15-u));if(u<1.0)w+=exp(-h*h)*smoothstep(0.0,0.15,u)*(1.0-smoothstep(0.86,1.0,u));}
	w=min(w,1.0)*hien*(1.0-smoothstep(0.40,0.54,t))*luoi;o=tren(vec4(mix(giua,sang,smoothstep(0.1,0.6,w)),0.94)*w,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
