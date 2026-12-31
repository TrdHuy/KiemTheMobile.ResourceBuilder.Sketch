shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cánh lửa: khí cam xòe trên đất, lõi vàng chảy quanh chân, hai chuỗi lửa vươn thành cánh, các vòng khí dâng lên.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(40.0, 150.0, 1) = 104.0; // Khí xòe rộng
uniform float loi : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi vàng
uniform float canh : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh lửa
uniform float sai_canh : hint_range(30.0, 110.0, 1) = 66.0; // Sải cánh
uniform float vong_dang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng dâng lên
uniform float khi_xoe : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí xòe đậm

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.93, 0.27, 0.0); // Màu khí
uniform vec3 giua : source_color = vec3(1.0, 0.68, 0.04); // Màu lửa
uniform vec3 sang : source_color = vec3(1.0, 0.96, 0.42); // Màu lõi
group_uniforms;

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,34.0),d=p/vec2(1.0,0.60);float r=length(d),a=atan(d.y,d.x),hien=smoothstep(0.04,0.18,t),tat=1.0-smoothstep(0.62,0.78,t),R=ban_kinh*(0.62+0.38*ra(t/0.60));vec4 o=vec4(0.0);
	float sg=texture(nhieu,vec2(a*1.11408,0.25)).r*texture(nhieu,vec2(a*1.75070,0.6)).r*2.0,sx=texture(nhieu,vec2(a*0.31831,0.8)).r,n1=texture(nhieu,p*0.020+vec2(0.0,t*0.8)).r,n2=texture(nhieu,p*0.052+vec2(0.0,t*1.3)).r;
	float L=R*(0.80+0.62*sx),k=(1.0-smoothstep(0.10,1.0,r/L))*(0.55+0.75*sg)*hien*tat;o=vec4(mix(toi,giua,smoothstep(0.55,1.0,k)*0.6),0.66)*min(k*0.95*khi_xoe,1.0);
	// lõi vàng chảy: sợi rối quanh chân
	float Rl=30.0+8.0*ra(t/0.5),e=1.0-smoothstep(0.45,1.0,r/Rl+(0.5-n1)*0.5),so=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);vec2 q=(p-vec2((z.x-0.5)*26.0,(z.y-0.6)*20.0))/vec2(1.0,0.62);float f=length(q)-(9.0+15.0*z.y)-3.0*sin(atan(q.y,q.x)*3.0+i*2.0+t*7.0);so+=exp(-f*f*0.75);}
	so=min(so,1.0)*(1.0-smoothstep(1.0,1.6,r/Rl));o=cong(o,vec4(mix(giua,sang,smoothstep(0.35,0.75,n2+0.25*e)),0.85)*max(e*0.90,so*0.85)*loi*hien*tat);
	// cánh: chuỗi đốm lửa đi từ đất vươn lên rồi khép trên đầu
	float mo=smoothstep(0.08,0.66,t),c=0.0;vec2 m=vec2(abs(p.x),p.y);
	for(float i=0.0;i<20.0;i+=1.0){float u=i/19.0;vec2 z=bam(i*2.7+hat_giong);float g=mix(mix(0.55,-0.25,u),mix(-0.55,-1.50,u),mo),dai_=sai_canh*mix(1.0+0.25*u,1.0+0.62*sin(u*1.57),mo);vec2 v=vec2(cos(g),sin(g))*dai_*vec2(1.0,mix(0.62,1.0,mo));v.x*=mix(0.35+0.75*u,1.0,mo);v+=(z-0.5)*15.0;float co=3.0+5.6*z.y;vec2 q=m-v;c+=exp(-dot(q,q)/(co*co))*(0.65+0.7*n2);}
	c*=canh*hien*(1.0-smoothstep(0.70,0.98,t));o=cong(o,vec4(mix(toi,mix(giua,sang,smoothstep(0.55,1.2,c)),smoothstep(0.0,0.45,c)),0.80)*min(c,1.0));
	// vòng khí dâng quanh người
	float w=0.0;for(float i=0.0;i<4.0;i+=1.0){float s=clamp((t-0.22-i*0.07)/0.55,0.0,1.0),Rv=22.0-i*2.0;vec2 q=(p+vec2(0.0,(10.0+i*17.0)*ra(s)))/vec2(1.0,0.86);float f=(length(q)-Rv)/1.7;w+=exp(-f*f)*smoothstep(0.0,0.15,s)*(1.0-smoothstep(0.70,1.0,s))*0.8;}
	w=min(w*vong_dang,1.0);o=cong(o,vec4(mix(toi,giua,0.75),0.75)*w*0.85);
	vec2 h=(p+vec2(0.0,26.0*ra(t/0.4)-8.0))/vec2(1.0,0.42);float cu=exp(-pow((length(h)-32.0)/1.5,2.0))*smoothstep(0.1,-0.5,h.y/32.0)*smoothstep(0.10,0.18,t)*(1.0-smoothstep(0.36,0.52,t));o=cong(o,vec4(sang,0.9)*cu);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
