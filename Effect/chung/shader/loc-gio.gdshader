shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Lốc gió liền khối: các lớp gió hình bát lồng sát dâng lên, sợi gió mảnh, chân sương có chớp, khí bay bao ngoài. Lặp nối liền.

group_uniforms Hinh;
uniform float ban_kinh_day : hint_range(10.0, 90.0, 1) = 36.0; // Bán kính đáy
uniform float ban_kinh_mieng : hint_range(15.0, 120.0, 1) = 60.0; // Bán kính miệng
uniform float cao_loc : hint_range(40.0, 240.0, 1) = 158.0; // Chiều cao
uniform float nghieng : hint_range(0.15, 0.8, 0.01) = 0.4; // Độ nghiêng
uniform float than_gio : hint_range(0.0, 2.0, 0.01) = 1.0; // Thân gió
uniform float van_gio : hint_range(0.0, 2.0, 0.01) = 1.0; // Vân gió
uniform float so_lop : hint_range(2.0, 8.0, 1) = 4.0; // Số lớp gió
uniform float soi_manh : hint_range(0.0, 2.0, 0.01) = 0.5; // Sợi gió mảnh
uniform float khoi_dinh : hint_range(0.0, 2.0, 0.01) = 0.0; // Khói quanh miệng
uniform float set_trong : hint_range(0.0, 1.5, 0.01) = 0.0; // Sét bên trong
uniform float nhanh_set : hint_range(0.0, 10.0, 1) = 0.0; // Số nhánh sét
uniform float day_set : hint_range(0.2, 2.0, 0.01) = 1.0; // Độ dày tia sét
uniform float dai_nhanh : hint_range(10.0, 70.0, 1) = 42.0; // Độ dài nhánh sét
uniform float chan_bang : hint_range(0.0, 2.0, 0.01) = 1.0; // Sương dưới chân
uniform float rong_chan : hint_range(30.0, 130.0, 1) = 86.0; // Độ rộng chân
uniform float chop_bang : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp dưới chân
uniform float soi_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Sợi khí bao ngoài
uniform float hat_tuyet : hint_range(0.0, 2.0, 0.01) = 0.8; // Hạt tuyết

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.44, 0.34, 0.20); // Màu đậm
uniform vec3 giua : source_color = vec3(0.86, 0.75, 0.52); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.96, 0.84); // Màu sáng
uniform vec3 bang_dam : source_color = vec3(0.07, 0.20, 0.80); // Màu chân đậm
uniform vec3 bang : source_color = vec3(0.12, 0.52, 1.0); // Màu chân
uniform vec3 bang_sang : source_color = vec3(0.60, 0.98, 1.0); // Màu chớp
uniform vec3 mau_set : source_color = vec3(0.98, 0.90, 0.45); // Màu sét
group_uniforms;

float rong(float h){return mix(ban_kinh_day,ban_kinh_mieng,pow(clamp(h,0.0,1.0),0.95));}
// một mặt của phễu: k = 1 là mặt trước, -1 là mặt sau. Trả về độ sáng của lớp gió tại điểm p
float mat_gio(vec2 p,float k){
	float h=clamp(-p.y/cao_loc,0.0,1.0),R=ban_kinh_day;for(int i=0;i<4;i++){R=rong(h);h=(sqrt(max(R*R-p.x*p.x,0.0))*nghieng*k-p.y)/cao_loc;}
	R=rong(h);float x=clamp(p.x/R,-1.0,1.0),g=asin(x)*k+(k<0.0?3.14159:0.0),mep=1.0-smoothstep(0.93,1.03,abs(p.x)/R);
	float tr=smoothstep(-0.02,0.10,h)*(1.0-smoothstep(0.70,1.0,h)),a=g/PI2;
	// lớp gió: mỗi lớp sáng dần lên miệng bát rồi gối vào lớp trên, trôi trọn một lớp mỗi vòng lặp
	float w=(texture(nhieu,vec2(a-t,h*0.9)).r-0.5),ll=fract(h*so_lop-t+w*0.10+0.10*sin(g+PI2*t)),lop_=ll*ll*(1.0-smoothstep(0.90,1.0,ll)),mieng=exp(-pow((ll-0.88)/0.075,2.0));
	float v=texture(nhieu,vec2(a-t,h*2.2+0.37)).r*0.6+texture(nhieu,vec2(a*2.0-2.0*t,h*5.0+0.1)).r*0.4,van=smoothstep(0.30,0.78,v);
	// sợi mảnh dày, đứt quãng theo vòng
	// các vành mảnh trơn, dày sít, mỗi vành sáng một đoạn cung riêng và hơi nghiêng khác nhau
	float soi=0.0;for(float j=0.0;j<3.0;j+=1.0){float f=(h*so_lop-t)*(j<0.5?4.0:(j<1.5?5.0:7.0))+(0.55+0.25*j)*sin(g+j*2.1)+j*0.33+w*0.35,k_=floor(f+0.5),fr=abs(f-k_),cu=texture(nhieu,vec2(a-t*(j<1.5?1.0:2.0),j*0.29+0.11)).r;soi+=exp(-fr*fr*(90.0-14.0*j))*smoothstep(0.30,0.66,cu)*(0.75-0.12*j);}
	float mi=exp(-pow((h-0.95)*cao_loc/5.0,2.0))*0.22;
	return ((0.16+lop_*0.55+mieng*0.35*(0.4+v))*mix(1.0,0.70+0.55*van,min(van_gio,1.0))+min(soi,1.0)*soi_manh*0.62+pow(abs(x),6.0)*0.10)*tr*mep+mi*mep*(0.4+v);
}
void fragment(){
	vec2 p=diem(UV);float lac=smoothstep(0.0,cao_loc,-p.y);vec2 pg=p-vec2(sin(PI2*(t+lac*0.4))*3.0*lac,0.0),q=p/vec2(1.0,nghieng+0.12);float r=length(q),g=atan(q.y,q.x),a=g/PI2;vec4 o=vec4(0.0),truoc=vec4(0.0);
	float mo_=0.5+0.5*cos(PI2*t),bung=1.0-mo_,RC=rong_chan;   // nửa vòng sương tỏa, nửa vòng tụ thành vành sáng
	float n=texture(nhieu,q*0.0085+vong(0.10)).r,n1=texture(nhieu,vec2(a+t,0.2+r*0.006)).r,n2=texture(nhieu,vec2(a*3.0-t,0.6+r*0.004)).r;
	// sương băng
	float x=(r/RC-0.62)/mix(0.24,0.34,mo_)+(n-0.5)*1.5,su=exp(-x*x)*(0.10+0.60*n1+0.75*n2*n2+0.25*n)*(1.0-smoothstep(0.86,1.12,r/RC));
	vec4 ch=quang(clamp(su,0.0,1.0)*chan_bang,bang_dam,bang,mix(bang,bang_sang,0.45),0.74);
	{float k=0.0,sg=0.0;for(float i=0.0;i<13.0;i+=1.0){vec2 z=bam(i*4.7+hat_giong+21.0);float gg=(i+0.5*z.x)/13.0*PI2;vec2 c=vec2(cos(gg),sin(gg)*(nghieng+0.10))*RC*(0.66+0.10*z.y)-vec2(0.0,RC*0.10*z.x),e=(p-c+(vec2(n,n1)-0.5)*16.0)/(RC*(0.19+0.10*z.y));float w=exp(-dot(e,e)*1.5)*(0.75+0.35*cos(PI2*(t-z.x)));k+=w;sg+=w*clamp(0.5-e.y*0.5,0.0,1.0);}
		float nk=texture(nhieu,p*0.0130+vong(0.06)).r*0.55+texture(nhieu,p*0.034-vong(0.08)+0.4).r*0.45,v=(1.0-exp(-k*1.1))*smoothstep(0.24,0.72,nk)*min(chan_bang,1.5)*0.70;float s0=clamp(sg/max(k,0.2)+(nk-0.5)*0.9,0.0,1.0);v=min(v,0.9);ch=tren(vec4(mix(mix(bang_dam,bang,smoothstep(0.15,0.6,s0)),bang_sang,smoothstep(0.60,1.05,s0)*0.7)*v,v*0.86),ch*0.45);}
	// hai vành băng gợn sát nhau, sáng khi tụ
	for(float i=0.0;i<3.0;i+=1.0){float d=r-RC*(0.60+0.10*i)*(1.0+(texture(nhieu,vec2(cos(g),sin(g))*0.13+i*0.31+vong(0.06)).r-0.5)*0.16),e=(exp(-d*d*0.16)+0.38*exp(-d*d*0.018))*(0.35+0.9*texture(nhieu,vec2(a*2.0-t,i*0.3)).r)*(0.12+0.55*bung)*(1.0-0.22*i);ch=tren(vec4(mix(bang,bang_sang,0.35+0.4*e)*e,e*0.62)*min(chan_bang,1.0),ch);}
	// chớp băng: chùm sáng tỏa gai, lóe lần lượt quanh vành
	if(chop_bang>0.0){float s=0.0,qs=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*5.7+hat_giong+2.0);float gg=(i+0.6*z.x)/7.0*PI2,lo=pow(0.5+0.5*cos(PI2*(t-0.30-0.45*z.y)),3.0);
			vec2 c=vec2(cos(gg),sin(gg)*(nghieng+0.12))*RC*(0.62+0.14*z.y),d=p-c;float rd=length(d),gd=atan(d.y,d.x),gai=0.80+0.45*texture(nhieu,vec2(gd*0.4775*2.0,i*0.17+0.1)).r,co_=(7.0+7.0*z.x)*gai;s+=exp(-rd*rd/(co_*co_*0.55))*lo;qs+=exp(-rd*rd/(co_*co_*3.2))*lo;}
		s=min(s*chop_bang,1.0);qs=min(qs*chop_bang,1.0);ch=tren(vec4(bang*qs*0.8,qs*0.42),ch);ch=tren(vec4(mix(bang_sang,vec3(1.0),0.55*s)*s,s*0.88),ch);}
	o=ch;
	if(khoi_dinh>0.0){float k=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*4.7+hat_giong+11.0);float gg=(i/9.0)*PI2+z.x,Rk=ban_kinh_mieng*(0.80+0.30*z.y);vec2 c=vec2(cos(gg)*Rk,sin(gg)*Rk*nghieng-cao_loc*(0.80+0.16*z.x))+vong(3.0);vec2 e=(p-c)/vec2(1.25,1.0)/(20.0+12.0*z.y);k+=exp(-dot(e,e)*1.6);}
		float nk=texture(nhieu,p*0.0075+vong(0.07)+0.3).r*0.6+texture(nhieu,p*0.019-vong(0.09)).r*0.4;k=(1.0-exp(-k*0.9))*smoothstep(0.25,0.75,nk)*khoi_dinh*0.55;o=tren(vec4(mix(bang_dam,bang,0.35+0.8*nk)*k,k*0.85),o);}
	// sợi khí bao ngoài: phần sau lưng vẽ trước thân, phần trước mặt vẽ sau
	if(soi_khi>0.0)for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong+4.0),z2=bam(i*6.1+9.0);float h=fract((i+0.7*z.x)/11.0+0.02),R=rong(h)*(1.22+0.26*z.y)+3.0;vec2 u=(p+vec2(0.0,h*cao_loc*1.02))/vec2(1.0,nghieng*(0.85+0.4*z2.x));float ru=length(u),gu=atan(u.y,u.x),s=fract(gu/PI2-t-z2.y),cu=smoothstep(0.42,0.86,s)*(1.0-smoothstep(0.90,1.0,s)),d=ru-R*(1.0+0.04*sin(gu+i*2.0));
		float e=(exp(-d*d*0.55)+0.7*exp(-pow(d-4.5-2.0*z.y,2.0)*0.9)+0.28*exp(-d*d*0.045))*cu*min(soi_khi,1.5)*(0.6+0.5*z2.x)*smoothstep(0.0,0.10,h)*(1.0-smoothstep(0.88,1.0,h)*0.5);e=min(e,1.0);
		vec4 v=vec4(mix(bang,bang_sang,0.45*e)*e,e*0.72);if(u.y<0.0)o=tren(v*0.75,o);else truoc=tren(v,truoc);}
	// thân gió: mặt sau rồi mặt trước
	float ms=mat_gio(pg,-1.0)*than_gio,mt=mat_gio(pg,1.0)*than_gio,tren_=clamp(-p.y/cao_loc,0.0,1.0);
	vec3 cs=mix(toi,giua,smoothstep(0.1,0.7,ms)),ct=mix(mix(toi,giua,smoothstep(0.05,0.45,mt)),sang,smoothstep(0.45,1.05,mt));
	ms=min(ms*0.46,0.6);mt=min(mt*0.60,0.80);o=tren(vec4(cs*ms,ms*0.85),o);o=tren(vec4(ct*mt,mt*0.86),o);
	if(set_trong>0.0){float k=floor(t*4.0),k3=k*3.0;vec2 A=vec2((bam(k+3.0).x-0.5)*34.0,-cao_loc*0.98),Z=vec2((bam(k+6.0).x-0.5)*12.0,6.0),v=Z-A;float L=length(v),d=tia_set_d(p,A,Z,k3,13.0),d2=99.0,d3=99.0;v/=L;
		// nhánh mọc từ đúng chỗ thân tia đi qua, xòe hai bên và chúc xuống; mỗi nhánh tách thêm một nhánh con
		for(float i=0.0;i<10.0;i+=1.0){if(i>=nhanh_set)break;vec2 z=bam(i*4.3+k*7.1+hat_giong+1.0),z2=bam(i*2.9+k*5.3+17.0);float h=0.10+0.76*(i+0.7*z.x)/nhanh_set,x=h*L,y=(gap(x/17.0+k3*3.3,k3)*1.5+gap(x/6.0,k3+7.0)*0.5)*13.0*smoothstep(0.0,0.18,h)*(1.0-0.5*smoothstep(0.8,1.0,h));
			vec2 c=A+v*x+vec2(-v.y,v.x)*y;float ben=mod(i+k,2.0)<0.5?1.0:-1.0,gn=0.35+0.75*z.y,l=dai_nhanh*(0.60+0.55*z2.x)*(1.0-0.30*h);vec2 u=vec2(ben*cos(gn),sin(gn)),m=c+u*l*0.48,e=c+u*l;d2=min(d2,tia_set_d(p,c,e,i*2.0+k3+5.0,7.0));
			float g2=gn+(z2.y<0.5?-0.75:0.70);d3=min(d3,tia_set_d(p,m,m+vec2(ben*cos(g2),sin(g2))*l*0.46,i*3.0+k3+9.0,4.5));}
		// lõi sáng mảnh, quầng cùng màu, không viền tối để nét nhỏ vẫn nổi
		if(nhanh_set<0.5){d2=99.0;d3=99.0;}float a1=1.0-smoothstep(1.3*day_set-0.5,1.3*day_set+0.6,d),a2=(1.0-smoothstep(0.9*day_set-0.5,0.9*day_set+0.6,d2))*0.95,a3=(1.0-smoothstep(0.6*day_set-0.5,0.6*day_set+0.6,d3))*0.85,loi=max(a1,max(a2,a3)),qs=max(exp(-d/4.0)*0.50,max(exp(-d2/3.0)*0.40,exp(-d3/2.4)*0.28));
		vec4 s=tren(vec4(mix(mau_set,vec3(1.0),0.30+0.45*a1)*loi,loi*0.96),vec4(mau_set*qs,qs*0.60));o=tren(s*min(set_trong,1.0),o);}
	o=tren(truoc,o);
	if(hat_tuyet>0.0){float s=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong*5.0),z2=bam(i*2.3+8.0);float hi=fract(z.x+t),gg=(z.y+t)*PI2,R=rong(hi)*(1.0+0.5*z2.x);s+=dom(p-vec2(cos(gg)*R,sin(gg)*R*nghieng-hi*cao_loc),0.9+1.2*z2.y)*sin(hi*3.1416);}
		s=min(s*hat_tuyet,1.0);o=cong(o,vec4(mix(bang_sang,vec3(1.0),0.6)*s,s*0.75));}
	COLOR=cuoi(net_chung(o,1.0,1.0,0.0))*COLOR.a;
}
