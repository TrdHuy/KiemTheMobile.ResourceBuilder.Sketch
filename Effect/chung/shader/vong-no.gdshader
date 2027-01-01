shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Nhiều vòng sáng nở lệch chỗ, lệch nhịp quanh điểm đặt; trong mỗi vòng có thể có sao, gai băng. Có thêm nền khí và nét lượn.

group_uniforms Hinh;
uniform float so_vong : hint_range(1.0, 9.0, 1) = 3.0; // Số vòng
uniform float ban_kinh : hint_range(8.0, 80.0, 1) = 34.0; // Bán kính vòng
uniform float rai : hint_range(0.0, 130.0, 1) = 14.0; // Rải rộng
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 1.0; // Độ nghiêng
uniform float net_vong : hint_range(0.0, 1.5, 0.01) = 1.0; // Nét vòng
uniform float vong_doi : hint_range(0.0, 1.0, 0.01) = 1.0; // Vòng đôi
uniform float mang : hint_range(0.0, 1.5, 0.01) = 0.4; // Màng trong vòng
uniform float gai_bang : hint_range(0.0, 1.5, 0.01) = 0.0; // Gai băng
uniform float sao : hint_range(0.0, 2.0, 0.01) = 0.0; // Sao giữa vòng
uniform float so_le : hint_range(0.0, 0.8, 0.01) = 0.45; // Nở so le
uniform float nen_khi : hint_range(0.0, 1.5, 0.01) = 0.0; // Nền khí
uniform float rong_nen : hint_range(20.0, 140.0, 1) = 80.0; // Bán kính nền
uniform float net_luon : hint_range(0.0, 1.5, 0.01) = 0.0; // Nét lượn quanh
uniform float chop : hint_range(0.0, 2.0, 0.01) = 0.0; // Chớp sao mở đầu
uniform float manh_vang : hint_range(0.0, 2.0, 0.01) = 0.6; // Mảnh văng
uniform float hai_mau : hint_range(0.0, 1.0, 0.01) = 0.0; // Xen màu hai

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.22, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.62, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.76, 0.95, 1.0); // Màu sáng
uniform vec3 mau_hai : source_color = vec3(0.86, 0.36, 0.96); // Màu thứ hai
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
// nét vòng mảnh, quầng hẹp để nhiều vòng chồng nhau không bị cháy trắng
vec4 net_vet(float d,float day,vec3 a_,vec3 b_,vec3 c_,float duc){float th=1.0-smoothstep(day-0.6,day+0.8,d),lo=1.0-smoothstep(0.0,day*0.9+0.2,d),q=exp(-d*d/(day*day*5.0+4.0))*0.30;return tren(vec4(mix(b_,c_,lo*0.7)*th,th*0.88),vec4(mix(a_,b_,0.7)*q,q*0.8))*duc;}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);vec4 o=vec4(0.0);float rong=max(rai,ban_kinh);
	if(nen_khi>0.0){float r=length(d),n=texture(nhieu,d*0.008+vec2(hat_giong,t*0.15)).r*0.6+texture(nhieu,d*0.021-vec2(t*0.2,0.3)).r*0.4,R=rong_nen*(0.45+0.55*ra(t/0.5)),e=(1.0-smoothstep(R*0.45,R,r+(n-0.5)*R*0.7))*(0.30+0.9*n)*bien(0.12,0.50);o=mem(e*nen_khi,toi,mix(toi,giua,0.75),sang,0.60);
		float b=(r-R*0.96)/(R*0.07);o=tren(mem(exp(-b*b)*(0.05+0.85*n)*nen_khi*bien(0.15,0.55),toi,giua,sang,0.62),o);}
	for(float i=0.0;i<9.0;i+=1.0){if(i>=so_vong)break;
		vec2 z=bam(i*5.3+hat_giong*2.0+1.0),z2=bam(i*3.1+hat_giong*7.0+4.0);float dau=i/max(so_vong,1.0)*so_le,k=clamp((t-dau)/(0.98-dau*0.55),0.0,1.0),gg=(i*0.618+0.12*z.x)*PI2;
		vec2 q=d-vec2(cos(gg),sin(gg))*rai*mix(0.55+0.45*z.y,0.35*z.y,step(i,0.5)*step(rai,ban_kinh));float r=length(q),R=ban_kinh*mix(0.42+0.50*z2.x,1.0,step(i,0.5))*(0.30+0.70*ra(k/0.8)),a=step(0.0001,k)*(1.0-muot(0.42,1.0,k)),mh=hai_mau*step(0.5,mod(i,2.0));
		vec3 g=mix(giua,mau_hai,mh),dm=mix(toi,mau_hai*0.45,mh),sg=mix(sang,mix(mau_hai,vec3(1.0),0.65),mh);
		if(mang>0.0){float x=r/R,e=(0.16+0.70*x*x*x)*(1.0-smoothstep(R-1.0,R+1.0,r))*mang;o=tren(mem(e,dm,g,sg,0.55)*a,o);}
		if(gai_bang>0.0){float an=atan(q.y,q.x),v=0.0,m=0.0;for(float j=-1.0;j<2.0;j+=1.0){float c=mod(floor((an/PI2+0.5)*22.0)+j+22.0,22.0);vec2 y=bam(c*2.3+i*31.0+hat_giong);float ga=((c+0.2+0.6*y.x)/22.0-0.5)*PI2;vec2 u=vec2(cos(ga),sin(ga));float l=dot(q,u),ng=dot(q,vec2(-u.y,u.x))+(gap(l/7.0+c,c+i*3.0))*2.6,den=R*(0.65+0.75*y.y),h=clamp((l-R*0.34)/(den-R*0.34),0.0,1.0),da=(0.5+R*0.050)*(1.0-h);v=max(v,(1.0-smoothstep(da-0.5,da+0.7,abs(ng)))*step(R*0.34,l)*step(l,den));m=max(m,exp(-ng*ng*0.09)*(1.0-h)*step(R*0.30,l)*step(l,den));}
			float vo=exp(-pow((r-R*0.38)/(R*0.10+1.0),2.0));o=tren(mem((m*0.55+vo*0.7)*gai_bang,dm,g,sg,0.75)*a,o);o=tren(vec4(mix(sg,vec3(1.0),0.45),0.92)*max(v,vo*0.55)*min(gai_bang,1.0)*a,o);}
		if(net_vong>0.0){o=tren(net_vet(abs(r-R),1.1+ban_kinh*0.014,dm,g,sg,1.0)*min(net_vong,1.0)*a,o);if(vong_doi>0.0)o=tren(net_vet(abs(r-R*0.76),0.9,dm,g,sg,0.85)*vong_doi*min(net_vong,1.0)*a,o);}
		if(sao>0.0){vec2 e=abs(p-(p-q*vec2(1.0,nghieng)));e=abs(q*vec2(1.0,nghieng));float c=R*0.30+1.5,s=exp(-dot(e,e)/(c*c*0.22))+0.75*exp(-e.x*0.9-e.y/c*1.5)+0.75*exp(-e.y*0.9-e.x/c*1.5);s=min(s*sao,1.0)*a*(0.75+0.25*sin(t*18.0+i*2.0));o=tren(mem(exp(-dot(e,e)/(c*c*1.6))*sao*a*0.8,dm,g,sg,0.5),o);o=tren(vec4(mix(sg,vec3(1.0),0.65)*s,s*0.84),o);}}
	if(net_luon>0.0){for(float i=0.0;i<6.0;i+=1.0){vec2 z=bam(i*4.7+hat_giong+2.0);vec2 w=xoay(i*1.07+z.x)*p/vec2(1.0,0.50+0.30*z.y);float R=rong_nen*(0.92+0.30*z.y)*(0.7+0.3*ra(t/0.4)),r=length(w),g=atan(w.y,w.x),s=fract(-g/PI2+t*1.2+i*0.37),dd=smoothstep(0.62,0.90,s)*(1.0-smoothstep(0.93,1.0,s));vec3 m=mix(giua,mau_hai,hai_mau*step(0.5,mod(i,2.0)));
			float b=(r-R)/(0.8+1.7*dd);o=tren(mem(exp(-b*b)*dd*net_luon*1.25,m*0.45,m,mix(m,vec3(1.0),0.7),0.90)*bien(0.10,0.60),o);}}
	if(manh_vang>0.0){float s=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong*11.0),z2=bam(i*4.3+6.0);float gg=z.x*PI2,xa=(rong+ban_kinh*0.4)*(0.2+0.85*z.y)*ra(t/0.8);s+=dom(d-vec2(cos(gg),sin(gg))*xa,1.0+1.2*z2.x)*(1.0-muot(0.40+0.35*z2.y,1.0,t));}s=min(s*manh_vang,1.0)*muot(0.05,0.2,t);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.72));}
	if(chop>0.0){vec2 e=abs(p);float c=ban_kinh,k=bien(0.10,0.18)*(1.0-muot(0.18,0.42,t)),s=exp(-dot(e,e)/(c*c*0.06))+0.8*exp(-e.x*0.55-e.y/c*2.0)+0.8*exp(-e.y*0.55-e.x/c*2.0);s=min(s*chop*k,1.0);float qg=exp(-dot(e,e)/(c*c*0.45))*k*chop;o=tren(mem(qg*0.8,toi,giua,sang,0.5),o);o=tren(vec4(mix(sang,vec3(1.0),0.7)*s,s*0.85),o);}
	COLOR=cuoi(net_chung(o*(1.0-muot(0.86,1.0,t)),1.0,1.0,0.0))*COLOR.a;
}
