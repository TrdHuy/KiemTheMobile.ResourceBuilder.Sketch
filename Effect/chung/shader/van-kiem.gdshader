shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vạn kiếm: một thanh kiếm lớn cắm thẳng xuống rồi nổ, kiếm khí bung kín mặt đất. Các vòng khí gối sát lên nhau thành một khối. Gốc tọa độ là chỗ kiếm cắm.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float ban_kinh : hint_range(80.0, 220.0, 1) = 208.0; // Bán kính
uniform float nghieng : hint_range(0.4, 1.0, 0.01) = 0.72; // Độ nghiêng mặt đất
uniform float co_kiem : hint_range(60.0, 240.0, 1) = 158.0; // Cỡ kiếm lớn
uniform float so_manh : hint_range(12.0, 60.0, 1) = 46.0; // Số mảnh kiếm khí
uniform float co_manh : hint_range(0.4, 2.0, 0.01) = 1.0; // Cỡ mảnh kiếm khí
uniform float chum_no : hint_range(0.0, 1.5, 0.01) = 1.0; // Chùm tinh thể lúc nổ
uniform float tam_tia : hint_range(0.0, 1.5, 0.01) = 1.0; // Tám tia dài
uniform float dai_tia : hint_range(0.1, 0.6, 0.01) = 0.38; // Độ dài tám tia
uniform float kiem_nho : hint_range(0.0, 6.0, 1) = 4.0; // Số kiếm nhỏ bay ra
uniform float sat_vong : hint_range(0.4, 2.0, 0.01) = 1.0; // Độ sát của các vòng
uniform float vong_khi : hint_range(0.0, 1.5, 0.01) = 1.0; // Vòng khí
uniform float vong_tim : hint_range(0.0, 1.5, 0.01) = 0.9; // Vòng tím
uniform float nen_khi : hint_range(0.0, 1.5, 0.01) = 1.0; // Khí trên mặt đất
uniform float suong_ngoai : hint_range(0.0, 1.5, 0.01) = 1.0; // Mép sương ngoài
uniform float tia_dung : hint_range(0.0, 1.5, 0.01) = 1.0; // Tia dựng phía sau
uniform float loi_chop : hint_range(0.0, 1.5, 0.01) = 1.0; // Lõi chớp
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lấp lánh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.09, 0.13, 0.62); // Màu đậm
uniform vec3 giua : source_color = vec3(0.12, 0.50, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.80, 0.97, 1.0); // Màu sáng
uniform vec3 ngoc : source_color = vec3(0.16, 0.80, 0.80); // Màu ngọc lam
uniform vec3 tim : source_color = vec3(0.68, 0.38, 0.96); // Màu vòng tím
group_uniforms;

// khuôn kiếm nằm ngang, mũi quay sang trái; q tính theo hướng mũi: x dọc thân, y ngang
vec2 doc_kiem(vec2 q,float dai_){vec2 c=vec2(textureSize(vat,0)),u=vec2(-q.x,q.y)*(c.x*0.89/dai_)/c+0.5;return texture(vat,u).rg;}
vec4 ve_kiem(vec2 q,float dai_,float them){
	vec2 h=doc_kiem(q,dai_);float w=clamp(fwidth(h.g)*0.9,0.02,0.25),a=smoothstep(0.5-w,0.5+w,h.g),bo=smoothstep(0.5-w*3.2,0.5-w*1.6,h.g)*dam()*0.75;
	vec4 o=vec4(mix(tong(0.22+0.72*h.r,toi,giua,sang),vec3(1.0),0.25*smoothstep(0.55,0.95,h.r)+them)*a,a*0.96);vec2 u=abs(vec2(q.x,q.y*3.1))/dai_;float o_=step(max(u.x,u.y),0.56);vec4 q_=vec4(giua*0.55,0.25)*smoothstep(0.12,0.5,h.g)*0.5;
	return tren(o,tren(vec4(toi*0.55*bo,bo),q_))*o_;
}
// mảnh kiếm khí: thoi nhọn dài 2l, nửa rộng w, x dọc hướng bay
vec4 manh(vec2 e,float l,float w,float trang){
	float h=e.x/l,b=w*(1.0-smoothstep(0.45,1.0,h))*smoothstep(-1.0,-0.55,h)*mix(0.72,1.0,smoothstep(-0.6,0.4,h)),d=abs(e.y)-b,co=step(abs(h),1.0),a=(1.0-smoothstep(-0.7,0.6,d))*co*smoothstep(0.1,0.7,b),bo=(1.0-smoothstep(0.4,1.7,d))*co*dam()*0.55;
	float qg=exp(-max(d,0.0)/4.0)*(1.0-smoothstep(0.7,1.25,abs(h)))*0.30;vec3 c=mix(mix(giua,ngoc,0.35),mix(sang,vec3(1.0),0.55),clamp(trang+0.55*(1.0-abs(e.y)/max(b,0.5))-0.25*step(0.0,e.y),0.0,1.0));
	return tren(vec4(c*a,a*0.92),tren(vec4(toi*0.6*bo,bo),vec4(giua*qg,qg*0.45)));
}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x),R=ban_kinh,R1=R*(0.86+0.14*ra(t/0.8)),env=muot(-0.06,0.03,t),tat=1.0-muot(0.66,1.0,t);vec4 o=vec4(0.0),truoc=vec4(0.0);
	float no=clamp((t-0.09)/0.42,0.0,1.0),bung=ra(no);
	// nền khí: một dải màu liền từ xanh đậm ra xanh dương, ngọc lam rồi sương bạc, mép gợn như mây
	vec2 tr=vec2(cos(g),sin(g));float may=1.0-abs(sin(g*4.5+1.1+1.4*sin(g*2.0+0.7)+t*0.5)),x=r/R1+(may-0.35)*0.085+(texture(nhieu,tr*0.040+vec2(0.3,t*0.06)).r-0.5)*0.16+(texture(nhieu,q*0.0030+vec2(0.2,-t*0.06)).r-0.5)*0.14;
	float soi=texture(nhieu,vec2(g*0.4775*8.0,r*0.0016-t*0.22)).r*0.65+texture(nhieu,vec2(g*0.4775*19.0,0.7+r*0.0008)).r*0.35;
	soi=mix(soi,0.52+(texture(nhieu,q*0.011+vec2(0.6,t*0.1)).r-0.5)*0.5,smoothstep(0.52,0.84,x));
	vec3 c=mix(toi,giua,smoothstep(0.34,0.72,x+(soi-0.5)*0.28));c=mix(c,ngoc,smoothstep(0.68,0.86,x));c=mix(c,mix(sang,vec3(0.86),0.35),smoothstep(0.84,0.98,x));
	float rong=muot(0.42,0.95,t)*0.62,a=mix(0.40,0.66,muot(0.06,0.28,t))*(0.55+0.85*soi)*(1.0-smoothstep(0.80,1.08,x)*(1.0-0.42*suong_ngoai))*(1.0-smoothstep(0.92,1.12,x));
	a*=mix(1.0,smoothstep(rong-0.12,rong+0.22,x+(soi-0.5)*0.35),muot(0.36,0.50,t));a=min(a*nen_khi,0.88)*tat;o=vec4(c*a*(0.92+0.30*soi),a*0.86);
	// các vòng nổ: mép ngoài sáng, đuôi dài vào trong nên vòng sau luôn gối lên vòng trước
	for(float i=5.0;i>=0.0;i-=1.0){
		float k=clamp((t-0.05-0.012*i)/0.50,0.0,1.0),Ri=R*(0.16+0.70*ra(k))*(1.0-0.135*i/sat_vong),rg=(texture(nhieu,tr*0.10+vec2(i*0.23,t*0.20)).r-0.5)*0.15+(texture(nhieu,tr*0.42+vec2(i*0.41,0.1)).r-0.5)*0.075,d=(r-Ri*(1.0+rg))/R;
		float e=(d>0.0?exp(-d*d*mix(2600.0,500.0,muot(0.20,0.46,t))):exp(d*mix(9.0,13.0,i/5.0)))*(0.55+0.65*soi),hi=muot(0.0,0.10,k)*(1.0-muot(0.34+0.02*i,0.70,t));vec3 m1=mod(i,2.0)<0.5?ngoc:giua;
		o=tren(quang(e*vong_khi*0.92,mix(toi,m1,0.35),m1,sang,0.62)*hi,o);
		float w=exp(-pow(d*R/1.5,2.0))*(0.15+0.85*soi);o=tren(vec4(mix(m1,sang,0.75)*w,w*0.75)*hi*min(vong_khi,1.0)*mix(0.60,0.16,muot(0.22,0.46,t)),o);
	}
	{vec2 u=(p+vec2(0.0,R*0.10*bung))/vec2(1.0,nghieng*1.12);float ru=length(u),k=clamp((t-0.07)/0.36,0.0,1.0),Ri=R*(0.14+0.42*ra(k)),d=(ru-Ri)/R,e=(d>0.0?exp(-d*d*700.0):exp(-d*d*52.0))*(0.62+0.35*soi);o=tren(quang(e*vong_tim,tim*0.55,tim,mix(tim,vec3(1.0),0.35),0.86)*muot(0.0,0.12,k)*(1.0-muot(0.34,0.62,t)),o);}
	// tia sáng dựng sau lưng kiếm
	if(tia_dung>0.0){float e=0.0,hi=muot(0.06,0.14,t)*(1.0-muot(0.26,0.46,t));for(float i=0.0;i<17.0;i+=1.0){vec2 z=bam(i*5.3+2.0);float xx=(i/16.0-0.5)*2.0,H=R*(0.42+0.40*z.x)*(1.0-0.35*abs(xx)),y=clamp(-p.y/H,0.0,1.0),dx=p.x-xx*R*0.30*(1.0+0.45*y);e+=exp(-dx*dx/(1.5+5.0*z.y))*(1.0-y)*smoothstep(0.0,0.10,y)*(0.4+0.6*z.y);}
		e=min(e*tia_dung,1.0)*hi;o=tren(vec4(mix(ngoc,sang,0.7)*e*0.85,e*0.45),o);}
	// kiếm khí: phần sau lưng kiếm lớn vào o, phần trước mặt vào truoc
	for(float i=0.0;i<60.0;i+=1.0){if(i>=so_manh)break;
		vec2 z=bam(i*3.7+hat_giong+1.0),z2=bam(i*5.9+hat_giong+7.0);float gg=i*2.39996+z.x*0.5,s=clamp((t-0.12-0.07*z.y)/0.74,0.0,1.0);if(s<=0.0)continue;
		vec2 v=vec2(cos(gg),sin(gg)*nghieng),cc=v*R*(0.10+(0.24+0.62*z2.x)*ra(s*1.15));float ng=length(v),l=R*(0.060+0.085*z2.y*z2.y)*co_manh*ng*(1.25-0.40*s);v/=ng;vec2 e=vec2(dot(p-cc,v),dot(p-cc,vec2(-v.y,v.x)));if(abs(e.x)>l*1.4+4.0||abs(e.y)>16.0)continue;
		vec4 m=manh(e,l,(1.9+1.7*z.y)*co_manh,0.05+0.75*(1.0-muot(0.20,0.75,s)))*muot(0.0,0.08,s)*(1.0-muot(0.70+0.2*z.x,1.0,s));if(v.y<0.12)o=tren(m,o);else truoc=tren(m,truoc);}
	// chùm tinh thể trắng lúc nổ và tám tia dài
	if(chum_no>0.0)for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*4.3+31.0);float gg=(i+0.7*z.x)/30.0*PI2,s=clamp((t-0.10-0.03*z.y)/0.34,0.0,1.0);if(s<=0.0||s>=1.0)continue;vec2 v=vec2(cos(gg),sin(gg)*nghieng);float ng=length(v),l=R*(0.10+0.08*z.y)*ng*ra(s*2.5);vec2 cc=v*R*(0.07+0.36*ra(s));v/=ng;vec2 e=vec2(dot(p-cc,v),dot(p-cc,vec2(-v.y,v.x)));
		vec4 m=manh(e,max(l,1.0),2.6+2.2*z.x,0.8)*smoothstep(9.0,14.0,l)*min(chum_no,1.0)*(1.0-muot(0.55,1.0,s));if(v.y<0.12)o=tren(m,o);else truoc=tren(m,truoc);}
	if(tam_tia>0.0)for(float i=0.0;i<8.0;i+=1.0){float gg=i*PI2/8.0,s=clamp((t-0.08)/0.52,0.0,1.0);if(s<=0.0)break;vec2 v=vec2(cos(gg),sin(gg)*nghieng);float ng=length(v),l=R*dai_tia*0.5*ng*ra(s*2.2);vec2 cc=v*R*(0.30+0.50*ra(s*1.3));v/=ng;vec2 e=vec2(dot(p-cc,v),dot(p-cc,vec2(-v.y,v.x)));
		vec4 m=manh(e,max(l,1.0),3.6,0.9)*smoothstep(9.0,14.0,l)*min(tam_tia,1.0)*muot(0.0,0.10,s)*(1.0-muot(0.62,1.0,s));if(v.y<0.12)o=tren(m,o);else truoc=tren(m,truoc);}
	for(float i=0.0;i<6.0;i+=1.0){if(i>=kiem_nho)break;float gg=(i<1.0?-0.95:(i<2.0?3.55:(i<3.0?0.95:(i<4.0?2.25:(i<5.0?-2.1:0.1))))),s=clamp((t-0.24-0.05*i)/0.70,0.0,1.0);if(s<=0.0)continue;vec2 v=vec2(cos(gg),sin(gg)*nghieng);float ng=length(v),L=co_kiem*0.36*(0.75+0.25*ng);vec2 cc=v*R*(0.22+0.52*ra(s));v/=ng;vec2 e=vec2(dot(p-cc,v),dot(p-cc,vec2(-v.y,v.x)));
		float ve=exp(-pow(e.y/3.2,2.0))*smoothstep(-1.5,-0.4,e.x/L)*(1.0-smoothstep(0.2,0.5,e.x/L));vec4 m=tren(ve_kiem(e,L,0.34),quang(ve*0.8,toi,giua,sang,0.6))*muot(0.0,0.10,s)*(1.0-muot(0.70,1.0,s));if(v.y<0.12)o=tren(m,o);else truoc=tren(m,truoc);}
	// lõi chớp ở chỗ kiếm cắm
	{float nl=texture(nhieu,vec2(p.x*0.022,p.y*0.012+t*1.2)).r,co_=R*(0.10+0.16*muot(0.04,0.16,t)*(1.0-muot(0.24,0.60,t))),e=exp(-dot(q,q)/(co_*co_))*1.25,cao_=R*0.34,w=R*0.062*(1.0+0.8*nl),y=clamp(-p.y/cao_,0.0,1.0),lua_=exp(-pow((p.x+(nl-0.5)*R*0.10*y)/(w*(1.0-0.7*y)),2.0))*(1.0-y)*(1.0-smoothstep(-R*0.02,R*0.05,p.y))*0.95;
		e=min((e*(1.0-muot(0.30,0.72,t))+lua_*muot(0.08,0.20,t))*loi_chop,1.2)*(1.0-muot(0.66,0.95,t));o=tren(quang(e,giua,sang,vec3(1.0),0.92),o);}
	// kiếm lớn: lao xuống, cắm ngập mũi rồi tan từ chuôi
	{float roi=clamp(t/0.07,0.0,1.0),L=co_kiem,mui=mix(-R*0.30,R*0.045,roi*roi),hi=1.0-muot(0.34,0.56,t);vec2 e=vec2(p.y-(mui-L*0.5),p.x);
		float duoi=muot(-0.05,0.02,t)*(1.0-muot(0.13,0.34,t)),y=clamp((mui-L*0.55-p.y)/(R*0.62),0.0,1.0),ve=(exp(-p.x*p.x*0.14)+0.55*exp(-pow(abs(p.x)-7.0,2.0)*0.6)+0.45*exp(-p.x*p.x*0.008)+0.5*exp(-pow(abs(p.x)-13.0,2.0)*0.9))*(1.0-y)*2.0*smoothstep(-248.0,-190.0,p.y)*step(p.y,mui-L*0.10)*(1.0-smoothstep(mui-L*0.75,mui-L*0.10,p.y));
		o=tren(quang(min(ve,1.1)*duoi,mix(giua,ngoc,0.3),mix(sang,ngoc,0.25),vec3(1.0),0.90),o);
		float qg=exp(-pow(p.x/(L*0.11),2.0))*(1.0-smoothstep(mui-L*0.2,mui+4.0,p.y))*smoothstep(mui-L*1.15,mui-L*0.8,p.y)*smoothstep(-250.0,-200.0,p.y)*0.5;o=tren(vec4(mix(giua,sang,0.3)*qg,qg*0.45)*hi,o);
		o=tren(ve_kiem(e,L,0.10+0.35*muot(0.06,0.12,t)*(1.0-muot(0.12,0.26,t)))*hi*(1.0-smoothstep(R*0.005,R*0.04,p.y)),o);}
	o=tren(truoc,o);
	if(sao>0.0){float s=0.0;for(float i=0.0;i<44.0;i+=1.0){vec2 z=bam(i*6.1+hat_giong+2.0),z2=bam(i*2.7+3.0);float gg=z.x*PI2;vec2 e=abs(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.35+0.60*z.y)*(0.6+0.4*bung));float nh=pow(0.5+0.5*sin(PI2*(t*1.6+z2.x)),2.0)*muot(0.18,0.30,t)*(1.0-muot(0.58,0.85,t));s+=(exp(-dot(e,e)*0.22)+0.9*exp(-e.x*0.9-e.y*0.10)+0.9*exp(-e.y*0.9-e.x*0.10))*nh*(0.3+0.7*z2.y);}
		s=min(s*sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.6)*s,s*0.75));}
	COLOR=cuoi(o*env)*COLOR.a;
}
