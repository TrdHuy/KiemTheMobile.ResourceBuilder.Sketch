shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Các vệt sao bay từ vòng sáng dưới đất lên tụ thành một ngôi sao trên đầu, rồi đất tỏa cánh sáng và bụi sao rơi xuống.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 48.0; // Bán kính vòng đất
uniform float nghieng : hint_range(0.25, 1.0, 0.01) = 0.5; // Độ nghiêng
uniform float cao_sao : hint_range(30.0, 200.0, 1) = 110.0; // Độ cao ngôi sao
uniform float co_sao : hint_range(4.0, 40.0, 1) = 13.0; // Cỡ ngôi sao
uniform float so_vet : hint_range(1.0, 8.0, 1) = 5.0; // Số vệt sao
uniform float so_canh : hint_range(6.0, 28.0, 1) = 18.0; // Số cánh trên đất
uniform float canh_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh sáng trên đất
uniform float bui_roi : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sao rơi

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.54, 0.39, 0.13); // Màu đậm
uniform vec3 giua : source_color = vec3(0.96, 0.83, 0.53); // Màu chính
uniform vec3 sang : source_color = vec3(1.00, 0.98, 0.91); // Màu sáng
group_uniforms;

// sao bốn cánh: lõi tròn và hai vệt chéo nhau
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.85*exp(-e.x*1.5-e.y*0.20)+0.85*exp(-e.y*1.5-e.x*0.20);}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng),dinh=vec2(0.0,-cao_sao);float r=length(q),g=atan(q.y,q.x),R=ban_kinh;vec4 o=vec4(0.0);
	float hien=bien(0.08,0.62),n=texture(nhieu,vec2(g*0.4775+t,r*0.01)).r;
	for(float i=0.0;i<3.0;i+=1.0){float Ri=R*(0.45+0.27*i)*mix(0.6,1.0,ra(t/0.3)),b=(r-Ri)/(R*0.05);o=tren(lop(exp(-b*b)*(0.55+0.7*n),toi,giua,sang,0.86),o);}
	o=tren(o,quang((1.0-smoothstep(R*0.2,R*1.25,r))*0.45,toi,giua,sang,0.40));
	if(canh_dat>0.0){float mo=ra((t-0.22)/0.35),a=abs(fract(g/PI2*so_canh+0.5)-0.5)*2.0,z=bam(floor(g/PI2*so_canh+0.5)*3.1).x,den=R*(1.10+0.50*z)*mo,x=clamp((r-R*0.35)/max(den-R*0.35,1.0),0.0,1.0),w=0.62*sin(3.1416*pow(x,0.6))*step(R*0.35,r)*step(r,den);
		float e=(1.0-smoothstep(w-0.18,w+0.02,a))*step(0.02,w)*(1.0-muot(0.50,0.80,t));o=tren(lop(e*canh_dat*0.95,toi,giua,sang,0.62),o);}
	o*=hien;
	for(float i=0.0;i<8.0;i+=1.0){if(i>=so_vet)break;vec2 z=bam(i*3.9+hat_giong+2.0);float s=(t-0.06-0.42*i/max(so_vet,1.0))/0.26;if(s<=0.0||s>=1.6)continue;float g0=(i*0.382+0.1)*PI2;vec2 a=vec2(cos(g0),sin(g0)*nghieng)*R*1.1,ga=mix(a,dinh,0.45)+vec2(cos(g0)*R*0.75,0.0);
		float k1=ra(min(s,1.0)),k0=max(s-0.55,0.0);k0=min(k0,1.0);float d=99.0,dv=0.0;vec2 tr=vec2(0.0);for(float j=0.0;j<7.0;j+=1.0){float x=mix(k0,k1,j/6.0);vec2 c=mix(mix(a,ga,x),mix(ga,dinh,x),x);if(j>0.0){float dd=doan(p,tr,c)-1.9*j/6.0;d=min(d,dd);}tr=c;}
		o=tren(net_sang(max(d,0.0),0.7,toi,giua,sang,1.0)*(1.0-muot(1.2,1.6,s)),o);float dau=exp(-dot(p-tr,p-tr)/14.0)*(1.0-muot(0.9,1.2,s));o=cong(o,vec4(mix(sang,vec3(1.0),0.6)*dau,dau*0.8));}
	float ks=muot(0.18,0.34,t)*(1.0-muot(0.62,0.80,t));vec2 e=p-dinh;float re=length(e)/co_sao,qg=exp(-re*re*0.42)*ks;o=tren(quang(qg*0.9,toi,giua,sang,0.6),o);float loi=min(exp(-re*re*2.2)*1.3+0.7*sao4(e,co_sao*0.22)+0.45*sao4(xoay(0.7854)*e,co_sao*0.14),1.0)*ks;o=tren(vec4(mix(sang,vec3(1.0),0.7)*loi,loi*0.92),o);
	if(bui_roi>0.0){float s=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+2.0);float k=clamp((t-0.40-0.25*z2.x)/0.36,0.0,1.0);s+=(dom(p-vec2((z.x-0.5)*R*2.3,mix(-cao_sao*(0.4+0.7*z.y),R*nghieng*(z2.y*1.6-0.6),k*k)),1.3+1.5*z2.y))*sin(k*3.1416);}
		s=min(s*bui_roi,1.0);o=cong(o,vec4(mix(sang,vec3(0.86,0.93,1.0),0.7)*s,s*0.75));}
	COLOR=cuoi(o*muot(-0.05,0.05,t))*COLOR.a;
}
