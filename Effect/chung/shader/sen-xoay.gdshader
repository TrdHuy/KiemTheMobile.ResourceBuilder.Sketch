shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đóa sen trong mờ xoay chậm trên vòng ấn chữ triện. Từng cánh là hình vẽ trong khuôn, uốn cong trong không gian rồi chiếu theo góc nhìn của game.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float co_sen : hint_range(20.0, 110.0, 1) = 50.0; // Cỡ đóa sen
uniform float so_canh : hint_range(4.0, 10.0, 1) = 6.0; // Số cánh mỗi lớp
uniform float be_canh : hint_range(0.5, 1.4, 0.01) = 0.80; // Bề ngang cánh
uniform float do_no : hint_range(0.0, 1.0, 0.01) = 0.5; // Độ nở
uniform float do_ro : hint_range(0.2, 1.5, 0.01) = 1.0; // Độ rõ của cánh
uniform float vien_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Viền vàng của cánh
uniform float nhuy_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Nhụy sáng
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.66; // Độ nghiêng
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 60.0; // Bán kính vòng ấn
uniform float vong_an : hint_range(0.0, 2.0, 0.01) = 0.62; // Vòng ấn
uniform float sao_canh : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao đầu cánh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.66, 0.40, 0.27); // Màu đầu cánh
uniform vec3 giua : source_color = vec3(0.93, 0.80, 0.67); // Màu cánh
uniform vec3 sang : source_color = vec3(1.00, 0.97, 0.90); // Màu gốc cánh
uniform vec3 mau_vien : source_color = vec3(1.00, 0.80, 0.38); // Màu viền cánh
uniform vec3 mau_vong : source_color = vec3(0.86, 0.68, 0.20); // Màu vòng ấn
group_uniforms;

const float SO_BUOC = 16.0;
// vị trí cánh và bốn chữ trong khuôn: tâm, cỡ
const vec4 CANH = vec4(0.2621,0.5000,0.3311,0.8889);
const vec4 CHU0 = vec4(0.5783,0.2996,0.1590,0.3152);
const vec4 CHU1 = vec4(0.8264,0.3006,0.1542,0.3115);
const vec4 CHU2 = vec4(0.5789,0.7092,0.1602,0.3124);
const vec4 CHU3 = vec4(0.8261,0.7101,0.1417,0.3068);
const float RONG = 0.5795;
const float CAO_KHUON = 256.0;
const float CAO_CHU = 90.8;
// điểm trên sống cánh: k 0 ở gốc, 1 ở đầu; g0 g1 là góc ngẩng ở gốc và đầu. Trả về khoảng cách ra ngoài và độ cao
vec2 song(float k,float L,float g0,float g1){float g=g0+(g1-g0)*k,d=g1-g0;return vec2(L*0.10+L*(sin(g)-sin(g0))/d,L*(cos(g0)-cos(g))/d);}
// chuyển mềm hoặc gom thành dải màu gọn theo nét toon. Không dùng fwidth vì nằm trong vòng lặp
float bac(float a,float b,float g,float e){return mix(smoothstep(a,b,e),smoothstep(g-0.025,g+0.025,e),toon);}
// sao bốn cánh: lõi tròn và hai vệt chéo nhau
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.85*exp(-e.x*1.5-e.y*0.20)+0.85*exp(-e.y*1.5-e.x*0.20);}
// một cánh ở góc g quanh tâm. Giải k sao cho điểm ảnh nằm trên đường ngang của cánh
vec4 canh(vec2 p,float g,float L,float g0,float g1,float ro){
	float c=cos(g),s=sin(g),cao=sqrt(1.0-nghieng*nghieng);vec2 T=vec2(-s,c*nghieng),N=vec2(c*nghieng,s);float np=dot(N,p),tt=dot(T,T);vec4 o=vec4(0.0);
	vec2 h=song(0.0,L,g0,g1);float f0=np-(h.x*nghieng-h.y*cao*s);
	for(float i=1.0;i<=SO_BUOC;i+=1.0){h=song(i/SO_BUOC,L,g0,g1);float f1=np-(h.x*nghieng-h.y*cao*s);
		if(f0*f1<=0.0&&abs(f0-f1)>0.00001){float k=(i-1.0+f0/(f0-f1))/SO_BUOC;h=song(k,L,g0,g1);vec2 C=vec2(h.x*c,h.x*s*nghieng-h.y*cao);float v=dot(p-C,T)/tt/(L*RONG*be_canh);
			if(abs(v)<0.56){vec2 w=CANH.xy+vec2(v,0.5-k)*CANH.zw;vec4 m=texture(vat,w);
				// khoảng cách mép theo điểm ảnh, cánh nhìn nghiêng thì mép hẹp lại
				float d=(m.g-0.5)*48.0*L/CAO_KHUON*mix(0.45,1.0,sqrt(tt)),f=mep_mem/0.72,a=smoothstep(-0.5*f,0.7*f,d),day_=0.9+0.9*toon,ria=(1.0-smoothstep(day_-0.6,day_+0.6*(1.0-0.6*toon),d))*a;
				float mat=0.5+0.5*dot(vec2(c,s),normalize(DEN_CHINH.xy)),e=mix(m.r,0.55,toon*0.9)*0.50+0.66*(1.0-k*k*k*0.6-k*0.4)+0.14*mat-0.06;
				vec3 mau=mix(mix(toi,giua,bac(0.12,0.52,0.42,e)),sang,bac(0.55,1.0,0.74,e));
				float duc=mix(0.74,0.58,smoothstep(0.1,0.8,k))*ro*do_ro;vec4 b=vec4(mau,1.0)*a*min(duc,0.96);
				b=tren(vec4(mix(mau_vien,vec3(1.0),0.12+0.45*mat*(1.0-k)),1.0)*ria*min(vien_vang*0.95,1.0)*mix(ro,1.0,0.5),b);float bo=smoothstep(-2.4,-0.9,d)*dam()*0.85*ro;b=tren(b,vec4(muc(toi)*bo,bo));o=tren(b,o);}}
		f0=f1;}
	return o;
}
// một lớp cánh, vẽ từ sau ra trước để lớp trước đè lên lớp sau
vec4 lop_canh(vec4 o,vec2 p,float lech_,float L,float g0,float g1,float ro){
	float b=PI2/so_canh,q=(t+lech_)*b,goc=floor((-PI2*0.25-q)/b+0.5);
	for(float i=0.0;i<so_canh;i+=1.0){float k=ceil(i*0.5)*(mod(i,2.0)<0.5?1.0:-1.0);o=tren(canh(p,q+(goc+k)*b,L,g0,g1,ro),o);}
	return o;
}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float R=ban_kinh,r=length(q),g=atan(q.y,q.x),cao=sqrt(1.0-nghieng*nghieng);vec4 o=vec4(0.0);
	// vòng ấn: hai cặp vành mảnh, chữ triện ở giữa, vệt sáng chạy quanh
	if(vong_an>0.0){float d=min(min(abs(r-R),abs(r-R*0.95)),min(abs(r-R*0.70),abs(r-R*0.665))),loe=0.55+0.45*pow(0.5+0.5*cos(g-t*PI2),3.0),n=16.0,b=PI2/n,i=floor(g/b+0.5),x=(g-i*b)*r,y=r-R*0.825,co_=R*0.19;
		vec2 u=vec2(-x,-y)/co_;int j=int(mod(i+n,4.0));vec4 z=j==0?CHU0:(j==1?CHU1:(j==2?CHU2:CHU3));float ch=0.0;
		if(abs(u.x)<0.62&&abs(u.y)<0.62){float m=(texture(vat,z.xy+vec2(-u.x,-u.y)*z.zw).g-0.5)*48.0*co_/CAO_CHU;ch=smoothstep(-0.45,0.40,m);}
		float e=max((1.0-smoothstep(0.2,1.2,d))*0.85,ch*0.80)*loe;o=vec4(mix(mau_vong,vec3(1.0),0.35*loe),0.92)*e*min(vong_an,1.4);o=clamp(o,0.0,1.0);
		o=tren(o,quang(exp(-pow((r-R*0.8)/(R*0.30),2.0))*0.34*vong_an,mau_vong*0.45,mau_vong,sang,0.45));}
	// ánh sáng mềm ngay dưới đóa sen
	float L=co_sen,no=mix(0.55,-0.10,do_no),l=length(p/vec2(1.0,0.8))/L;o=tren(quang(exp(-l*l*3.2)*0.85*nhuy_sang,toi,giua,sang,0.42),o);
	o=lop_canh(o,p,0.0,L*1.16,-0.04+no*0.2,no*0.4,0.70);
	o=lop_canh(o,p,0.5,L*1.06,0.34+no*0.4,0.80+no,0.82);
	o=lop_canh(o,p,0.22,L*0.82,0.86+no*0.4,1.36+no*0.5,0.90);
	// nhụy: quầng trắng, đài nhụy sẫm nhỏ ở giữa
	vec2 z=p-vec2(0.0,-L*0.10*cao);float s=exp(-dot(z/vec2(1.0,0.75),z/vec2(1.0,0.75))/(L*L*0.075))*nhuy_sang*(0.80+0.10*sin(t*PI2));s=min(s,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.7)*0.62);
	float dn=length((z+vec2(0.0,L*0.03))/vec2(1.0,0.72)),nh=1.0-smoothstep(L*0.055,L*0.105,dn);o=tren(vec4(mix(toi*0.75,giua,smoothstep(0.0,L*0.10,dn)),1.0)*nh*0.62,o);
	// sao lấp lánh ở đầu cánh lớp ngoài
	if(sao_canh>0.0){float s1=0.0,b=PI2/so_canh;for(float i=0.0;i<so_canh;i+=1.0){for(float j=0.0;j<2.0;j+=1.0){float gg=(i+t+j*0.5)*b,L1=j<0.5?L*1.16:L*1.06,g0=j<0.5?-0.04+no*0.2:0.34+no*0.4,g1=j<0.5?no*0.4:0.80+no;vec2 h=song(0.97,L1,g0,g1);
			vec2 C=vec2(h.x*cos(gg),h.x*sin(gg)*nghieng-h.y*cao);float nhay=pow(max(0.5+0.5*cos(gg*2.0-1.1+j*1.7),0.0),4.0);s1+=sao4(p-C,1.15)*nhay;}}
		s1=min(s1*sao_canh,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.6)*s1,s1*0.75));}
	COLOR=cuoi(o)*COLOR.a;
}
