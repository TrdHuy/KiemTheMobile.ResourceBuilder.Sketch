shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Trận độc trên đất: mặt rêu lục lấm tấm, nửa sau ánh lam tím, lòng trận trong suốt. Đốm ngọc sáng theo cặp quanh vành,
// lưỡi lửa quét quanh lòng trận, tơ lửa vàng bật từ vành bay ra ngoài, cong dần rồi tan. Quầng ngoài gợn sóng. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(25.0, 90.0, 1) = 51.0; // Bán kính trận
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.71; // Độ nghiêng
uniform float mat_reu : hint_range(0.0, 1.5, 0.01) = 1.0; // Mặt rêu
uniform float anh_lam : hint_range(0.0, 2.0, 0.01) = 1.0; // Ánh lam tím phía sau
uniform float dom_ngoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm ngọc
uniform float to_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ lửa vàng bay ra
uniform float so_to : hint_range(3.0, 10.0, 1) = 6.0; // Số tơ lửa
uniform float luoi_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Lưỡi lửa trong lòng
uniform float quet : hint_range(0.0, 720.0, 10) = 240.0; // Lưỡi lửa quét nhanh
uniform float quang_ngoai : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng ngoài

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.17, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.76, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(0.80, 1.0, 0.44); // Màu sáng
uniform vec3 mau_lua : source_color = vec3(0.90, 0.72, 0.16); // Màu tơ lửa
uniform vec3 mau_dom : source_color = vec3(0.16, 0.94, 0.66); // Màu đốm
uniform vec3 mau_lam : source_color = vec3(0.13, 0.12, 0.52); // Màu lam tím
group_uniforms;

float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}
float lech_goc(float a){return mod(a+PI2*0.5,PI2)-PI2*0.5;}
// vệt lửa dọc theo góc: a0 là đầu dẫn, dai_ là độ dài góc, mỏng dần về đuôi; trả về độ đậm
float vet_lua(float a,float r,float a0,float dai_,float r0,float xoan,float day_,float hat){
	float x=-lech_goc(a-a0)/dai_;if(x<0.0||x>1.0)return 0.0;
	float w=day_*pow(x,0.45)*(1.0-x)*2.1,c=r-(r0+xoan*x+1.6*sin(x*7.0+hat)),n=min_hat(vec2(x*5.0+hat*3.0,c*0.55+hat*9.0));
	float soi=min_hat(vec2(x*3.0+hat*7.0,c*0.85+x*5.0+hat*2.0));
	return (1.0-smoothstep(w*0.30,w+0.8,abs(c)+(n-0.5)*w*1.0))*mix(0.45,1.0,smoothstep(0.20,0.62,soi));
}
// tơ lửa bật ra: đường cong từ gốc hướng ra ngoài rồi ngả theo chiều xoay, phình ở một phần ba, nhọn ở ngọn. x: độ đậm, y: vị trí dọc tơ
vec2 to_cong(vec2 d,float g,float r0,float L,float cg,float w0,float hat){
	vec2 n=vec2(cos(g),sin(g)),k=vec2(-n.y,n.x),A=n*r0,B=n*(r0+L*0.62)-k*L*0.10*(1.0-cg),C=n*(r0+L*mix(0.95,0.55,cg))+k*L*mix(0.30,0.95,cg);
	if(length(d-B)>L*1.3)return vec2(0.0);float gan=99.0,x=0.0,ph=0.0;vec2 a=A;
	for(float i=1.0;i<=8.0;i+=1.0){float h=i/8.0;vec2 b=mix(mix(A,B,h),mix(B,C,h),h),v=b-a,e=d-a;float u=clamp(dot(e,v)/max(dot(v,v),0.01),0.0,1.0),l=length(e-v*u);if(l<gan){gan=l;x=(i-1.0+u)/8.0;ph=sign(e.x*v.y-e.y*v.x);}a=b;}
	float w=w0*pow(sin(pow(clamp(x,0.0,1.0),0.62)*3.1416),0.8),nh=min_hat(vec2(x*6.0+hat*5.0,gan*ph*0.9+hat*3.0));
	return vec2((1.0-smoothstep(w*0.30,w+0.55,gan+(nh-0.45)*w*1.1))*smoothstep(0.0,0.5,w),x);
}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float R=ban_kinh,r=length(d),a=atan(d.y,d.x),y=r/R;vec2 ng=vec2(cos(a),sin(a));vec4 o=vec4(0.0);
	// quầng ngoài gợn sóng, chậm rãi phập phồng
	float mep=1.24+0.14*min_hat(ng*4.5+30.0)+0.045*sin(a*11.0+sin(t*PI2)*0.9+2.0*min_hat(ng*2.0))+0.02*sin(t*PI2),qn=(1.0-smoothstep(mep-0.26,mep,y));
	o=vec4(mix(toi,giua,0.55),0.50)*qn*(0.26+0.26*(1.0-smoothstep(1.0,mep,y)))*smoothstep(0.25,0.75,y)*quang_ngoai;
	// mặt rêu: hạt mịn chồng mảng lớn, vành ngoài sẫm, lòng trận rỗng lệch về phía sau
	vec2 dl=d-vec2(0.0,-R*0.07);float yl=length(dl)/R,hat=min_hat(p/vec2(1.15,0.95)+50.0)*0.55+min_hat(p/2.3+9.0)*0.45,mang=may(d/13.0+4.0),dia=1.0-smoothstep(0.96,1.0,y),long_=smoothstep(0.24+0.10*mang,0.50+0.10*mang,yl);
	float do_=smoothstep(0.32,0.90,hat*0.60+mang*0.50)*mix(1.0,0.30,smoothstep(0.84,0.97,y))*(0.75+0.25*smoothstep(0.4,0.65,y));
	vec4 reu=vec4(mix(toi,giua,do_),0.95)*dia*mix(0.07,0.94,long_);reu.rgb+=mix(giua,sang,0.35)*0.50*pow(max(do_,0.0),3.0)*dia*long_;
	// nửa sau ánh lam tím, có khe sáng tỏa từ tâm
	float sau=smoothstep(-0.05,0.55,-d.y/R/max(y,0.1))*smoothstep(0.20,0.36,yl)*(1.0-smoothstep(0.55,1.02,yl+(mang-0.5)*0.7))*dia,khe=smoothstep(0.62,0.95,min_hat(vec2(a*9.0+40.0,yl*2.0)));
	reu=tren(vec4(mix(mau_lam*0.55,mix(mau_lam,vec3(0.50,0.24,0.95),0.75),khe),0.92)*sau*(0.55+0.45*hat)*min(anh_lam,1.2)*(1.0-0.55*smoothstep(0.45,0.75,do_))*0.85,reu);
	o=tren(net_chung(reu*min(mat_reu,1.0),1.0,1.0,1.0),o); // nét toon và viền chỉ ăn vào mặt trận
	// tia mảnh tỏa trong lòng, vành nước mờ lan ra
	float ti=smoothstep(0.80,1.0,min_hat(vec2((a/PI2+0.5)*46.0,2.0)))*(1.0-smoothstep(0.25,0.55,yl))*smoothstep(0.02,0.10,yl);o=cong(o,vec4(mix(mau_dom,vec3(0.7,0.9,0.9),0.5),0.5)*ti*0.42*mat_reu);
	float vn=0.0;for(float i=0.0;i<4.0;i+=1.0){float k=fract(t+i*0.25),l=(yl-(0.20+0.38*k))*R;vn+=exp(-l*l*1.4)*sin(k*3.1416);}o=cong(o,vec4(mix(giua,mau_dom,0.4),0.6)*min(vn,1.0)*0.34*mat_reu);
	float xuong=exp(-pow(lech_goc(a-1.47)*r/0.9,2.0))*smoothstep(0.25,0.45,y)*(1.0-smoothstep(0.85,1.05,y));o=cong(o,vec4(giua*1.2,0.6)*xuong*0.7*mat_reu);
	// đốm ngọc theo cụm hai ba hạt quanh vành
	float f=0.0,fq=0.0;for(float i=0.0;i<26.0;i+=1.0){float cum=floor(i/2.0);vec2 z=bam(cum*2.9+4.0),z2=bam(i*4.3+2.0);float g=cum*PI2/13.0+(z.x-0.5)*0.30+(mod(i,2.0)-0.5)*0.13,rr=R*(0.74+0.14*z.y+0.03*(z2.y-0.5)),s=0.42+0.58*pow(0.5+0.5*cos(t*PI2+(z2.x-0.5)*1.8),1.4);vec2 c=p-vec2(cos(g),sin(g)*nghieng)*rr;float l=dot(c,c);f+=exp(-l/(1.0+2.2*z2.x))*s;fq+=exp(-l/(11.0+9.0*z2.x))*s;}
	o=cong(o,vec4(mau_dom*0.85,0.7)*min(fq,1.0)*0.66*dom_ngoc);o=cong(o,vec4(mix(mau_dom,vec3(1.0),0.62),0.95)*min(f,1.0)*dom_ngoc);
	// lưỡi lửa quét quanh lòng trận: bùng lên, chạy theo chiều xoay rồi tàn
	float l1=0.0;vec4 la=vec4(0.0);for(float i=0.0;i<3.0;i+=1.0){float k=clamp((t-0.06-0.07*i)/0.80,0.0,1.0),en=smoothstep(0.0,0.22,k)*(1.0-smoothstep(0.62,1.0,k)),a0=radians(-10.0+quet*k)+i*2.5,m=vet_lua(a,yl*R,a0,1.75-0.25*i,R*(0.40+0.05*i),R*(0.20-0.05*i),10.0-1.6*i,i*2.0+1.0)*en;l1=max(l1,m);}
	la=vec4(mix(mix(giua,sang,0.75),vec3(1.0,0.97,0.74),smoothstep(0.55,1.0,l1)),0.9)*l1*min(luoi_lua,1.3)*0.92;o=cong(o,vec4(giua,0.5)*smoothstep(0.0,0.35,l1)*0.45*luoi_lua);
	// tơ lửa vàng: hai lượt, lượt ngoài bay ra trước, lượt trong nối sau
	float tl=0.0,nh=0.0;for(float j=0.0;j<2.0;j+=1.0){float k=clamp((t-0.05-0.10*j)/(0.93-0.10*j),0.0,1.0),en=smoothstep(0.0,0.16,k)*(1.0-smoothstep(0.66,1.0,k)),b=PI2/so_to;
		for(float i=0.0;i<so_to;i+=1.0){vec2 z=bam(i*3.7+j*11.0+hat_giong);float g=i*b+j*b*0.45+(z.x-0.5)*0.30+0.32*k,L=R*mix(0.40,0.28,j)*(0.8+0.4*z.y)*(1.0-0.40*smoothstep(0.55,1.0,k)),r0=R*(mix(0.84,0.62,j)+mix(0.34,0.24,j)*k);vec2 m=to_cong(d,g,r0,L,smoothstep(0.1,1.0,k),mix(3.1,2.5,j)*(1.0-0.45*k),i+j*7.0);m.x*=en;if(m.x>tl){tl=m.x;nh=m.y;}}}
	vec4 tv=vec4(mix(mix(mau_lua,sang,0.45),mau_lua*0.92,nh),0.85)*tl*min(to_lua,1.2)*mix(0.92,0.62,nh);
	o=tren(net_chung(tren(tv,la),1.0,0.0,1.0),o);COLOR=cuoi(o)*COLOR.a;
}
