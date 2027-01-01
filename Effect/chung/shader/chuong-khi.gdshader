shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chuông vàng úp quanh người, nhìn chếch từ trên xuống: mặt đỉnh tròn, vai chia múi, đai chạm nổi cong theo thân, chân có vành núm; quầng lam và vành khí quét quanh.
group_uniforms Hinh;
uniform float nua_rong : hint_range(20.0, 100.0, 1) = 64.0; // Chuông rộng
uniform float cao : hint_range(40.0, 210.0, 1) = 170.0; // Chuông cao
uniform float goc_nhin : hint_range(10.0, 70.0, 1) = 40.0; // Góc nhìn từ trên xuống (độ)
uniform float so_num : hint_range(6.0, 20.0, 1) = 12.0; // Số núm
uniform float than : hint_range(0.0, 2.0, 0.01) = 1.0; // Thân chuông
uniform float hoa_van : hint_range(0.0, 2.0, 0.01) = 1.0; // Hoa văn
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng lam
uniform float vanh_quet : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành khí quét
uniform float chop_chan : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp dưới chân

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.42, 0.17, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.66, 0.04); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.95, 0.50); // Màu sáng
uniform vec3 mau_quang : source_color = vec3(0.20, 0.30, 0.95); // Màu quầng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

float ban_(float u){float a=1.0-clamp(u/0.40,0.0,1.0);return nua_rong*sqrt(max(1.0-pow(a,2.2),0.0))*(0.86+0.14*u);}   // nửa rộng theo quãng tính từ đỉnh, 0 ở đỉnh
void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.05,0.18,t)*(1.0-smoothstep(0.72,0.95,t)),chay=1.0-smoothstep(0.30,0.62,t),sn=sin(radians(goc_nhin)),cs=cos(radians(goc_nhin)),H=max(cao-nua_rong*(sn+0.15),10.0)/cs,y0=-cao*0.5+nua_rong*0.14;vec4 o=vec4(0.0);
	vec2 d=(p-vec2(0.0,y0+H*cs))/vec2(1.0,sn);float rd=length(d),ad=atan(d.y,d.x),n=may(p/7.0),nb=min_hat(vec2(rd/2.2,cos(ad*0.5+0.8)*6.0+20.0));
	// quầng lam gãy cạnh sau chuông và ánh đỏ sát thân
	vec2 q=(p-vec2(0.0,-cao*0.04))/vec2(1.0,1.02);float aq=atan(q.y,q.x),e=0.0;for(float i=0.0;i<5.0;i+=1.0){float g=PI2/(5.0+i),b=mod(aq+i*0.9+t*(1.2+i*0.5)+g*0.5,g)-g*0.5,l=length(q)*cos(b)-nua_rong*(1.28+0.05*i);e+=exp(-pow(l/(3.0+6.0*o_bam(vec2(i,2.0))),2.0))*smoothstep(0.42,0.82,min_hat(vec2(cos(aq),sin(aq))*2.6+vec2(20.0+i*9.0,t*5.0+9.0)))*(0.15+0.95*min_hat(vec2(l/1.1+40.0,cos(aq*0.5+0.8)*9.0+20.0+i*7.0)));}
	o=vec4(mix(mau_quang*0.7,vec3(0.62,0.12,0.06),smoothstep(1.35,0.95,length(q)/nua_rong)),0.62)*exp(-pow((length(q)/nua_rong-1.14)/0.24,2.0))*0.62*hao_quang*hien*mix(0.35,1.0,chay);o=cong(o,vec4(mau_quang*1.1,0.78)*min(e,1.0)*0.72*hao_quang*hien*chay);
	// nửa sau vành khí quét trên đất
	float Rv=nua_rong*mix(1.22,1.52,t),vq=0.0;for(float i=0.0;i<4.0;i+=1.0){float g=mod(ad-1.2+i*0.9-t*4.0,PI2)/PI2,l=(rd-Rv*(1.0-0.045*i))/(0.8+4.5*g*g);vq+=exp(-l*l)*smoothstep(0.15,0.95,g)*(1.0-smoothstep(0.95,1.0,g))*(0.45+0.75*nb);}vec4 vanh=vec4(mix(mix(mau_quang,sang,0.35),vec3(0.72,0.66,0.08),smoothstep(0.30,0.52,t)),0.80)*min(vq,1.0)*0.82*smoothstep(0.0,0.12,t)*(1.0-smoothstep(0.86,1.0,t))*vanh_quet;
	float truoc=smoothstep(-0.10,0.10,d.y/nua_rong);o=cong(o,vanh*(1.0-truoc));
	// tia sáng hắt ra dưới chân
	float tia=smoothstep(0.52,0.80,min_hat(vec2(atan(d.x,d.y)*11.0+60.0,rd/26.0+t*2.0)));o=cong(o,vec4(mix(giua,vec3(0.62,0.72,0.62),smoothstep(1.0,1.5,rd/nua_rong)),0.65)*tia*smoothstep(0.92,1.05,rd/nua_rong)*(1.0-smoothstep(1.15,1.65,rd/nua_rong))*truoc*0.42*hien*mix(0.35,1.0,chay)*chop_chan);
	// thân: tìm điểm nhìn thấy trên mặt tròn xoay. uh là quãng từ đỉnh nơi mặt cắt x vừa chạm thân
	float x=abs(p.x),trong=0.0,u=0.0,z=0.0;if(x<ban_(1.0)){float a=0.0,b=1.0;for(int i=0;i<12;i++){float m=(a+b)*0.5;if(ban_(m)<x)a=m;else b=m;}float uh=b,yh=y0+uh*H*cs;
		if(p.y>=yh){a=uh;b=1.0;for(int i=0;i<14;i++){float m=(a+b)*0.5,rm=ban_(m);if(y0+m*H*cs+sqrt(max(rm*rm-x*x,0.0))*sn<p.y)a=m;else b=m;}u=(a+b)*0.5;float r1=ban_(u);z=sqrt(max(r1*r1-x*x,0.0));trong=1.0-smoothstep(-0.8,0.6,p.y-(y0+H*cs+sqrt(max(pow(ban_(1.0),2.0)-x*x,0.0))*sn));}
		else{float yt=yh,ut=uh;for(int i=1;i<=22;i++){float m=uh+0.30*float(i)/22.0,rm=ban_(m),zz=sqrt(max(rm*rm-x*x,0.0)),ym=y0+m*H*cs-zz*sn;if(ym<=p.y){u=mix(ut,m,(yt-p.y)/max(yt-ym,0.001));trong=1.0;break;}if(ym>yt){trong=1.0-smoothstep(0.0,1.2,yt-p.y);u=ut;break;}yt=ym;ut=m;}float r2=ban_(u);z=-sqrt(max(r2*r2-x*x,0.0));}}
	if(trong>0.0){float r=ban_(u),ph=atan(p.x,z),xo=ph+t*0.9,mui=PI2/so_num,id=floor(xo/mui),f=(xo/mui-id)*2.0-1.0;
		// pháp tuyến gần đúng: độ dốc thân cho biết mặt nghiêng về phía mắt bao nhiêu
		float r3=(ban_(min(u+0.01,1.0))-ban_(max(u-0.01,0.0)))/(0.02*H),nl=1.0/sqrt(1.0+r3*r3),nhin=clamp((cos(ph)*cs+r3*sn)*nl,0.0,1.0),mep=pow(1.0-nhin,2.6),anh=clamp((cos(ph-0.5)*0.55+r3*0.62)*nl,0.0,1.0);
		float dia=r/nua_rong,vk=exp(-pow((dia-0.31)*nua_rong/1.1,2.0))*step(u,0.12),trong_dia=(1.0-smoothstep(0.29,0.31,dia))*step(u,0.12),nan=smoothstep(0.62,0.95,abs(fract(xo/PI2*18.0)*2.0-1.0));
		float dv=0.0,rn=0.0;for(float i=0.0;i<3.0;i+=1.0){float k=i<1.0?0.215:(i<2.0?0.405:0.765),w=(u-k)*H;dv+=exp(-pow(w/0.9,2.0))+0.75*exp(-pow((w-4.2)/0.8,2.0));rn+=exp(-pow((w-2.1)/0.9,2.0))+exp(-pow((w+2.0)/0.8,2.0));}
		float vai=smoothstep(0.31,0.34,dia)*(1.0-smoothstep(0.195,0.205,u)),mv=smoothstep(0.80,0.62,abs(f)),gan=min_hat(vec2(f*3.0+id*7.0+90.0,u*30.0));
		// hoa văn chạm: đối xứng quanh giữa mỗi múi như mặt thú
		vec2 h=vec2(abs(f)*r*mui*0.5/2.3,u*H/2.5);float cz=min_hat(h+vec2(7.0,3.0))*0.62+min_hat(h*2.1+31.0)*0.38,ch=smoothstep(0.44,0.56,cz)*max(smoothstep(0.235,0.25,u)*(1.0-smoothstep(0.385,0.395,u)),smoothstep(0.435,0.45,u)*(1.0-smoothstep(0.745,0.755,u))),kc=smoothstep(0.86,0.97,abs(f))*step(0.235,u)*(1.0-smoothstep(0.745,0.755,u));
		float v=clamp(dv+vk*1.1+trong_dia*nan*0.7+vai*mv*(0.35+0.55*gan)+ch*(0.62+0.38*anh),0.0,1.0)*hoa_van,rai=clamp(rn+kc*0.8+vai*(1.0-mv)*0.9+(1.0-ch)*0.35*step(0.235,u)*step(u,0.755),0.0,1.0)*hoa_van;
		float dam=mix(0.72,1.0,chay);vec4 m=vec4(mix(mix(toi,giua,0.30+0.55*anh+0.45*mep),toi*0.45,min(rai,1.0)*0.75),0.90)*mix(0.34,0.74,chay)*mix(1.0,0.72,nhin);m=tren(vec4(mix(giua,sang,clamp(0.05+0.70*anh+0.22*chay*v,0.0,1.0)),0.95)*min(v,1.0)*mix(0.50,0.96,chay),m);m=cong(m,vec4(mix(giua,sang,0.25),0.7)*mep*0.80+vec4(giua,0.35)*0.20*chay);m=tren(vec4(toi*0.8,0.8)*exp(-pow((u-0.845)*H/1.0,2.0))*0.7,m);m=cong(m,vec4(sang,0.9)*(exp(-pow((u-0.985)*H/1.6,2.0))+0.6*exp(-pow((u-0.82)*H/1.0,2.0)))*0.62);
		o=tren(m*trong*than*hien*dam,o);
		// ánh quét chạy quanh thân
		float g=mod(ph-t*7.0+3.1416,PI2)-3.1416;o=cong(o,vec4(sang,0.85)*exp(-g*g/0.10)*trong*(0.18+0.75*min(v,1.0))*0.75*than*hien*chay);}
	// vành núm tròn quanh chân: chỉ thấy nửa trước, núm trước đè núm bên
	for(float i=0.0;i<20.0;i+=1.0){if(i>=so_num)break;float b=(i+0.5)/so_num*PI2-0.9*t,c=cos(b);if(c<-0.12)continue;float rr=ban_(0.94)*1.0;vec2 k=p-vec2(sin(b)*rr,y0+0.93*H*cs+c*rr*sn);float Rn=nua_rong*0.155;vec2 kk=vec2(k.x/max(0.45+0.55*c,0.3),k.y);float l=length(kk),m=1.0-smoothstep(Rn-0.9,Rn+0.5,l);
		float s=clamp(0.62-dot(kk,vec2(0.5,0.85))/Rn*0.55,0.0,1.0),lo=length(kk-vec2(0.0,1.0))/(Rn*0.52);vec4 nu=vec4(mix(toi,giua,0.35+0.65*s),0.95)*m;nu=tren(vec4(mix(toi*0.7,sang,smoothstep(0.30,0.85,1.0-length(kk-vec2(-1.2,-1.0))/(Rn*0.62))),0.95)*(1.0-smoothstep(0.86,1.05,lo))*m,nu);nu=cong(nu,vec4(sang,0.9)*(exp(-pow((l-Rn+0.8)/0.9,2.0))*0.75+exp(-pow((lo-1.0)*Rn*0.52/0.8,2.0))*0.45)*m);o=tren(nu*than*hien*mix(0.72,0.98,chay),o);}
	o=cong(o,vanh*truoc);
	// chớp trắng ở chân lúc chuông đậm nhất
	for(float i=0.0;i<3.0;i+=1.0){float g=1.5708+(i-1.0)*0.85+0.2;vec2 c=p-vec2(cos(g)*nua_rong,y0+H*cs+sin(g)*nua_rong*sn);o=cong(o,vec4(vec3(1.0,0.86,0.56),0.9)*(exp(-dot(c,c)/90.0)*0.8+exp(-abs(c.x)*0.9-abs(c.y)*0.10)*0.7)*smoothstep(0.14,0.28,t)*(1.0-smoothstep(0.34,0.52,t))*chop_chan);}
	COLOR=cuoi(net_chung(o,0.0,0.0,1.0))*COLOR.a;
}
