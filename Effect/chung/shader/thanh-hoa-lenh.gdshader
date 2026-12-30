shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Thánh hỏa lệnh: tấm lệnh hình ngọn lửa có chữ hỏa, xoay một vòng, bừng sáng rồi vỡ thành tàn lửa.

group_uniforms Hinh;
uniform float cao_lenh : hint_range(50.0, 200.0, 1) = 104.0; // Chiều cao lệnh
uniform float so_xoay : hint_range(0.0, 2.0, 1) = 1.0; // Số nửa vòng xoay
uniform float luc_no : hint_range(0.3, 0.8, 0.01) = 0.52; // Lúc vỡ
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float tan_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.12, 0.42, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.52, 0.92, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(0.98, 1.0, 0.56); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float H=cao_lenh*0.5,k=clamp((t-luc_no)/(1.0-luc_no),0.0,1.0),xo=muot(0.06,luc_no*0.95,t),cx=cos(xo*3.1416*so_xoay);cx=(cx<0.0?-1.0:1.0)*max(abs(cx),0.16);vec4 o=vec4(0.0);
	vec2 e=vec2(p.x/cx,p.y)/H;e.x-=0.10*e.y*sin(xo*3.1416*so_xoay);e*=1.0-0.12*ra(k);float bu=abs(cx)*H;   // e trong khoảng -1..1
	float r0=length(p)/H,hq=exp(-r0*r0*1.5)*hao_quang*muot(0.0,0.14,t)*(1.0-muot(0.45,1.0,k));o=quang(hq*0.55,toi,giua,sang,0.50);
	// thân: khung trứng, viền lửa răng cong, đế
	float y=e.y-0.06,ln=length(vec2(e.x*(1.0+0.28*(1.0-smoothstep(-0.7,0.3,y))),y*0.94)),g=atan(e.x,-y),ng=abs(g)/PI2*2.0,rg=fract(ng*8.5-(ln-0.6)*1.1),len=pow(1.0-rg,1.4)*0.32*(1.0-smoothstep(0.60,0.98,ng))+0.06*(1.0-smoothstep(0.0,0.35,ng));
	float ng_=(0.66+len-ln)*bu,tr=(0.52-ln)*bu,de=-hop(e-vec2(0.0,0.76),vec2(0.44-0.10*abs(e.y-0.76)*7.0,0.055))*bu;float ngoai=max(ng_,de);
	float than=smoothstep(-0.7,0.7,ngoai),khung=than*(1.0-smoothstep(-0.7,0.7,tr)),long_=smoothstep(-0.7,0.7,tr);
	vec2 c=e*2.05+vec2(0.0,-0.02);float chu=min(doan(c,vec2(0.0,-0.62),vec2(0.0,-0.10)),min(doan(c,vec2(0.0,-0.10),vec2(-0.20,0.28)),doan(c,vec2(-0.20,0.28),vec2(-0.54,0.58))));chu=min(chu,min(doan(c,vec2(0.0,-0.10),vec2(0.22,0.28)),doan(c,vec2(0.22,0.28),vec2(0.56,0.56))));chu=min(chu,min(doan(c,vec2(-0.46,-0.26),vec2(-0.30,0.04)),doan(c,vec2(0.46,-0.30),vec2(0.28,0.02))));float dc=(chu-0.085)*bu*0.49;
	float n=texture(nhieu,p*0.016+vec2(0.2,t*0.3)).r*0.6+texture(nhieu,p*0.040+vec2(0.7,t*0.5)).r*0.4,con=1.0-smoothstep(-0.10,0.06,k*1.05-n)*step(0.001,k),anh=0.5+0.5*dot(normalize(e+0.001),vec2(0.6,-0.7));
	float ek=0.36+0.30*anh+0.30*exp(-pow((ng_-2.0)/2.0,2.0))+0.45*exp(-pow(tr/1.8,2.0));vec4 l=vec4(tong(clamp(ek,0.0,1.0),toi,giua,sang),0.92)*khung;l=tren(l,vec4(toi*0.55,0.62)*long_);
	float ch=1.0-smoothstep(-0.6,0.7,dc);l=tren(vec4(sang*ch,ch)*long_*0.95,l);float qc=exp(-max(dc,0.0)/3.5)*0.4*long_;l=cong(l,vec4(giua*qc,qc*0.4));l.rgb+=sang*exp(-pow((e.x+e.y*0.5-mix(-1.8,1.8,clamp(t/luc_no,0.0,1.0)))*3.5,2.0))*0.30*l.a;
	float mep=(1.0-smoothstep(0.0,0.16,abs(k*1.05-0.04-n)))*step(0.001,k)*than;l=l*con;l=tren(vec4(sang*mep,mep*0.9)*(1.0-muot(0.7,1.0,k)),l);o=tren(l*muot(0.0,0.08,t),o);
	// lúc vỡ: chớp, vòng sóng, mảnh lửa bay lên
	float cp=exp(-r0*r0*7.0)*muot(luc_no-0.14,luc_no+0.02,t)*(1.0-muot(0.08,0.55,k));o=tren(vec4(mix(sang,vec3(1.0),0.7)*cp,cp*0.88),o);float b=(r0-0.25-0.95*ra(k))/0.045;o=tren(quang(exp(-b*b)*step(0.001,k)*(1.0-muot(0.3,0.9,k)),toi,giua,sang,0.70),o);
	if(tan_lua>0.0){float s=0.0,m=0.0;for(float i=0.0;i<40.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+3.0);float gg=i*2.39996,v=clamp((k-0.12*z2.x)/0.88,0.0,1.0);vec2 d=p-vec2(cos(gg),sin(gg))*H*sqrt(z.y)*(0.75+0.55*ra(v))+vec2(sin(v*5.0+i)*3.0,H*0.40*v*v);float w=step(0.001,v)*(1.0-muot(0.60,1.0,v));m+=exp(-dot(d,d)/(6.0+16.0*z2.y))*w;vec2 a=abs(d);s+=(dom(d,1.2)+0.6*exp(-a.x*1.0-a.y*0.25)+0.6*exp(-a.y*1.0-a.x*0.25))*w*step(0.55,z2.y);}
		o=tren(quang(min(m*0.75*tan_lua,1.0),toi,giua,sang,0.82),o);s=min(s*tan_lua,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*s,s*0.7));}
	COLOR=cuoi(o)*COLOR.a;
}
