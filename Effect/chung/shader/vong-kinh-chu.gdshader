shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòng kinh văn: các chữ phát sáng đứng quanh vành trụ, bay lên hoặc hạ xuống và để lại bụi sáng. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(12.0, 110.0, 1) = 42.0; // Bán kính
uniform float nghieng : hint_range(0.2, 1.0, 0.01) = 0.55; // Độ nghiêng
uniform float so_chu : hint_range(3.0, 20.0, 1) = 12.0; // Số chữ
uniform float co_chu : hint_range(3.0, 24.0, 0.5) = 7.0; // Cỡ chữ
uniform float so_tang : hint_range(1.0, 3.0, 1) = 1.0; // Số tầng
uniform float cach_tang : hint_range(0.0, 60.0, 1) = 26.0; // Cách tầng
uniform float di_xuong : hint_range(-120.0, 120.0, 1) = 60.0; // Quãng hạ xuống (âm là bay lên)
uniform float so_quay : hint_range(-2.0, 2.0, 1) = 1.0; // Số vòng quay
uniform float so_le : hint_range(0.0, 60.0, 1) = 0.0; // Chữ so le cao thấp
uniform float quang_vanh : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng quanh vành
uniform float bui_theo : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sáng theo sau
uniform float vong_dat : hint_range(0.0, 1.5, 0.01) = 0.0; // Vòng tròn mảnh
uniform float lech_vong : hint_range(-80.0, 80.0, 1) = 30.0; // Độ thấp của vòng mảnh
uniform float sao_chop : hint_range(0.0, 1.5, 0.01) = 0.0; // Sao chớp ở giữa
uniform float tia_dung : hint_range(0.0, 1.5, 0.01) = 0.0; // Tia đứng phóng lên
uniform float sao : hint_range(0.0, 2.0, 0.01) = 0.0; // Sao lấp lánh
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 1.0; // Hiện rồi tắt
uniform float giu_cuoi : hint_range(0.0, 1.0, 0.01) = 0.0; // Giữ khung cuối

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.40, 0.34, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(0.94, 0.84, 0.22); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.84); // Màu sáng
group_uniforms;

// nét chữ phạn mô phỏng: gạch đầu, thân cong, móc; e trong khoảng -1..1, trả về khoảng cách
float chu(vec2 e,float k){vec2 z=bam(k*3.1+1.0),z2=bam(k*5.7+2.0);float d=doan(e,vec2(-0.75,-0.72),vec2(0.75,-0.72+0.16*(z.x-0.5)));
	float m=mod(floor(k*1.0+0.5),4.0),lat=z.y>0.5?1.0:-1.0;vec2 a=vec2(e.x*lat,e.y);
	if(m<0.5){d=min(d,doan(a,vec2(0.40,-0.72),vec2(0.30,0.85)));vec2 c=a-vec2(-0.20,0.02);d=min(d,max(abs(length(c)-0.36),c.x-0.22));d=min(d,doan(a,vec2(-0.05,0.36),vec2(0.34,0.10)));}
	else if(m<1.5){vec2 c=a-vec2(0.02,-0.24),c2=a-vec2(0.02,0.42);d=min(d,max(abs(length(c)-0.33),-c.x-0.16));d=min(d,max(abs(length(c2)-0.36),-c2.x-0.10));d=min(d,length(a-vec2(-0.55,0.05))-0.05);}
	else if(m<2.5){d=min(d,doan(a,vec2(0.0,-0.72),vec2(0.0,0.10)));vec2 c=a-vec2(0.0,0.42);d=min(d,max(abs(length(c)-0.36),c.y-0.20));d=min(d,doan(a,vec2(0.34,0.55),vec2(0.66,0.88)));d=min(d,doan(a,vec2(-0.50,-0.30),vec2(0.0,-0.12)));}
	else{d=min(d,doan(a,vec2(-0.42,-0.72),vec2(-0.46,0.30)));vec2 c=a-vec2(-0.10,0.34);d=min(d,max(abs(length(c)-0.36),-c.y-0.05));d=min(d,doan(a,vec2(0.26,0.30),vec2(0.44,-0.40)));d=min(d,length(a-vec2(0.05,-0.22))-0.08);}
	return d+0.03*(z.x-0.5);}
// một nửa vành: truoc = 1 là nửa phía trước
vec4 nua(vec2 p,float R,float truoc,float kt,float quay){float x=p.x/R;if(abs(x)>0.995)return vec4(0.0);float s=sqrt(1.0-x*x)*truoc,g=atan(s,x)-quay,o_=floor(g/PI2*so_chu+0.5),gc=o_/so_chu*PI2+quay;float id=mod(o_+so_chu*4.0,so_chu);
	float ng=max(abs(sin(gc)),0.22);vec2 c=vec2(cos(gc)*R,sin(gc)*R*nghieng+(mod(id*2.0,5.0)/4.0-0.5)*so_le);vec2 e=(p-c)/vec2(ng,1.0)/co_chu;if(length(e)>2.3)return vec4(0.0);
	float d=chu(vec2(e.x*truoc,e.y),id+kt)*co_chu;vec4 v=net_sang(max(d,0.0),co_chu*0.13,toi,giua,sang,1.0);return v*(truoc>0.0?1.0:0.62)*(1.0-smoothstep(1.2,2.3,length(e)));}
void fragment(){
	vec2 p=diem(UV);float env=mix(1.0,muot(0.0,0.12,t)*(1.0-(1.0-giu_cuoi)*muot(0.70,1.0,t)),vao_ra),R=ban_kinh*mix(1.0,0.86+0.14*ra(t/0.4),vao_ra),y0=mix(-0.5,0.5,muot(0.0,0.95,t))*di_xuong,quay=t*so_quay*PI2*mix(1.0,0.35,vao_ra);vec4 o=vec4(0.0);float huong_=di_xuong<0.0?-1.0:1.0;
	if(vong_dat>0.0){vec2 u=(p-vec2(0.0,lech_vong))/vec2(1.0,0.86);float ru=length(u),s=0.55+0.45*sin(atan(u.y,u.x)-t*PI2);o=tren(net_sang(abs(ru-R*0.94),0.7+0.8*s,toi,giua,sang,0.55+0.45*s)*min(vong_dat,1.0),o);}
	// bụi sáng nằm giữa vành hiện tại và chỗ vành vừa đi qua
	if(bui_theo>0.0){float dai_=abs(di_xuong)*0.30+12.0,xa=clamp(-(p.y-y0)*huong_/dai_,-1.0,1.6);vec2 q=(p-vec2(0.0,y0))/vec2(1.0,nghieng);float x=p.x/(R*1.08),n=texture(nhieu,p*0.016+vong(0.04)).r*0.5+texture(nhieu,p*0.036-vong(0.05)+0.3).r*0.5;
		float e=(1.0-smoothstep(0.65,1.10,abs(x)))*smoothstep(-0.9,0.1,xa)*(1.0-smoothstep(0.2,1.5,xa))*(0.45+0.55*x*x)*smoothstep(0.40,0.66,n);o=tren(quang(e*bui_theo*0.72,toi,giua,sang,0.50),o);}
	vec4 sau=vec4(0.0),tr=vec4(0.0);for(float i=0.0;i<3.0;i+=1.0){if(i>=so_tang)break;vec2 u=p-vec2(0.0,y0+(i-(so_tang-1.0)*0.5)*cach_tang);vec2 q=u/vec2(1.0,nghieng);float r=length(q),w=co_chu*1.25,b=(r-R)/w,n=texture(nhieu,vec2(atan(q.y,q.x)*0.4775+t,0.3)).r,e=exp(-b*b)*(0.55+0.5*n)*quang_vanh*0.62;vec4 v=quang(e,toi,giua,sang,0.62);
		float lech_=i*1.7,qi=quay*(mod(i,2.0)<0.5?1.0:-1.0)+lech_;if(q.y<0.0)sau=tren(v,sau);else tr=tren(v,tr);sau=tren(nua(u,R,-1.0,i*5.0,qi),sau);tr=tren(nua(u,R,1.0,i*5.0,qi),tr);}
	o=tren(sau,o);
	if(tia_dung>0.0){for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.3+2.0),z2=bam(i*2.1+7.0);float g=(i+z.x*0.5)/9.0*PI2,k=clamp((t-0.38*z2.x)/0.55,0.0,1.0);vec2 u=p-vec2(cos(g)*R*1.15,sin(g)*R*nghieng+lech_vong-k*R*1.5);float d=length(vec2(u.x,max(max(-u.y,u.y-R*0.75),0.0))),h=clamp(1.0-u.y/(R*0.75),0.0,1.0);o=tren(net_sang(d,0.7,toi,giua,sang,1.0)*sin(k*3.1416)*(0.15+0.85*h)*min(tia_dung,1.0),o);}}
	if(sao_chop>0.0){vec2 e=abs(p-vec2(0.0,lech_vong*0.45));float s=(exp(-dot(e,e)/(R*R*0.018))+exp(-e.x*0.8-e.y*4.0/R)+exp(-e.y*0.8-e.x*4.0/R))*muot(0.02,0.14,t)*(1.0-muot(0.20,0.52,t))*sao_chop;s=min(s,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.6)*s,s*0.85),o);}
	o=tren(tr,o);
	if(sao>0.0){float s=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*6.1+2.0),z2=bam(i*2.7+3.0);vec2 e=abs(p-vec2((z.x-0.5)*R*2.3,(z.y-0.5)*(R*nghieng*2.0+so_le+co_chu*4.0)));float nh=pow(0.5+0.5*sin(PI2*(t+z2.x)),2.0);s+=(exp(-dot(e,e)*0.40)+0.8*exp(-e.x*1.1-e.y*0.20)+0.8*exp(-e.y*1.1-e.x*0.20))*nh*(0.5+0.5*z2.y);}
		s=min(s*sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*s,s*0.7));}
	COLOR=cuoi(o*env)*COLOR.a;
}
