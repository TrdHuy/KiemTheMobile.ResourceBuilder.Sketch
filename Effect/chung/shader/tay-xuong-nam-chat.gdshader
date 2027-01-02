shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đất nứt thành hố, đầu ngón tay xương nhú lên rồi cả bàn tay vươn cao, nắm chặt lại và rực vàng, sau đó vỡ tan thành khí lục với từng chùm bọt bay tỏa ra,
// mặt đất dội sóng. Khuôn có ba phần: tay xòe, tay nắm, hố nứt.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_tay : hint_range(70.0, 180.0, 1) = 132.0; // Tay cao
uniform float ban_kinh : hint_range(20.0, 60.0, 1) = 38.0; // Miệng hố rộng
uniform float ho_nut : hint_range(0.0, 2.0, 0.01) = 1.0; // Hố nứt
uniform float khoi_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí lục
uniform float bot_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Bọt khí
uniform float song_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Sóng đất

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.00, 0.10, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(0.03, 0.50, 0.06); // Màu chính
uniform vec3 sang : source_color = vec3(0.36, 0.86, 0.40); // Màu sáng
uniform vec3 mau_vang : source_color = vec3(0.60, 0.58, 0.02); // Màu tay rực
uniform vec3 mau_ho : source_color = vec3(0.10, 0.145, 0.125); // Màu đá hố
group_uniforms;

const vec2 HO = vec2(-1.0, 26.0);   // tâm miệng hố
// cắt một phần khuôn: neo đặt ở gốc q, mỗi điểm khuôn bằng s điểm hình; trả về sáng tối, độ phủ, khoảng cách tới mép (dương là bên trong)
vec3 cat_(vec2 q,vec2 neo,vec2 tren_,vec2 duoi,float s){
	vec2 w=neo+q/s;if(w.x<tren_.x||w.x>duoi.x||w.y<tren_.y||w.y>duoi.y)return vec3(0.0,0.0,-24.0);
	vec4 k=texture(vat,w/vec2(textureSize(vat,0)));float d=(k.g-0.5)*48.0*s;return vec3(k.r,smoothstep(-0.55,0.65,d),d);
}
float nh_(vec2 v){return texture(nhieu,v).r;}
void fragment(){
	vec2 p=diem(UV),c=p-HO,d=c/vec2(1.0,0.62);float r=length(d),R=ban_kinh,hien=smoothstep(-0.10,0.10,t),tat=1.0-smoothstep(0.80,0.99,t),n=nh_(p*0.013+vec2(0.0,t*0.5))*0.6+nh_(p*0.027+vec2(0.4,t*0.9))*0.4;vec4 mem=vec4(0.0),o=vec4(0.0);
	// sóng đất dội ra: gờ tối mềm, mép trước đậm
	for(float i=0.0;i<2.0;i+=1.0){float k=(t-0.30-0.09*i)/0.46;if(k<=0.0||k>=1.0)continue;float Rs=R*mix(1.25,2.25,ra(k)),l=r-Rs;mem=tren(vec4(vec3(0.05,0.07,0.06),0.9)*(exp(-pow(l/3.2,2.0))*0.9+0.55*smoothstep(-15.0,0.0,l)*(1.0-smoothstep(0.0,2.0,l)))*(0.35+0.65*smoothstep(-0.5,0.9,d.y/Rs))*(1.0-k)*song_dat,mem);}
	// khí lục: cột khói mảnh lúc trồi, rồi bùng quanh miệng hố
	vec2 q=p-vec2(-4.0,mix(-28.0,-62.0,ra(t/0.5)));float cot=(1.0-smoothstep(0.1,1.0,length(q/vec2(25.0,40.0))+(0.5-n)*0.7))*smoothstep(0.0,0.10,t)*(1.0-smoothstep(0.34,0.56,t));
	float no_=smoothstep(0.22,0.38,t)*(1.0-smoothstep(0.50,0.74,t)),kb=mix(0.55,1.0,ra((t-0.18)/0.35));vec2 b=c-vec2(0.0,-10.0-14.0*t);float bung=(1.0-smoothstep(0.15,1.0,length(b/vec2(R*2.15,R*1.5))/kb+(0.5-n)*0.62))*no_;
	mem=cong(mem,vec4(mix(toi*2.0,giua,0.45+0.55*n),0.80)*(cot*0.34+bung*1.0)*khoi_luc);
	mem=mem*((1.0-pow(1.0-min(mem.a,0.995),2.0))/max(mem.a,0.002));
	// hố nứt
	float s=R/(84.8);vec3 h=cat_(c,vec2(618.1,256.3),vec2(490.4,152.8),vec2(747.9,359.7),s);float mieng=1.0-smoothstep(0.84,0.94,r/R),hh=hien*tat*min(ho_nut,1.0);
	vec3 mh=mix(mix(vec3(0.0),mau_ho,smoothstep(0.05,0.55,h.x)),mau_ho*3.0,smoothstep(0.50,0.95,h.x));mh=mix(mh,mh*0.55+vec3(0.0,0.05,0.02)*n,mieng);mh+=giua*mieng*(0.04+0.28*no_)*(0.2+1.6*n)*0.7;
	o=vec4(mau_ho*0.22+giua*(0.02+0.18*no_)*(0.2+1.6*n)*0.7,1.0)*(1.0-smoothstep(0.88,0.94,r/R));o=tren(vec4(mh,1.0)*h.y,o)*hh;
	// bàn tay: ngón nhú, vươn hết, rồi nắm lại rực vàng
	float S=cao_tay/(466.0),len=mix(0.34,1.0,smoothstep(0.03,0.15,t)),nam=step(0.255,t),vg=smoothstep(0.22,0.27,t)*(1.0-0.55*smoothstep(0.34,0.46,t)),ht=hien*(1.0-smoothstep(0.38,0.60,t));
	float truoc=sqrt(max(1.0-pow(c.x/(R*0.90),2.0),0.0))*R*0.62*0.42,che=(1.0-smoothstep(HO.y+truoc-3.0,HO.y+truoc+2.5,p.y))*smoothstep(R*0.98,R*0.88,max(abs(c.x),0.0)*step(4.0,p.y));
	vec2 e=p-vec2(2.0,34.0);vec3 v;if(nam<0.5)v=cat_(e-vec2(0.0,cao_tay*(1.0-len)),vec2(110.8,488.5),vec2(18.4,8.9),vec2(220.3,498.6),S);else{float co=1.0+0.05*sin(t*60.0)*(1.0-smoothstep(0.3,0.4,t));v=cat_((e-vec2(0.0,17.0+26.0*smoothstep(0.36,0.56,t)))/vec2(1.12*co,1.0),vec2(358.1,488.5),vec2(280.9,162.9),vec2(450.0,498.6),S);}
	float vun=nam*smoothstep(0.38,0.58,t);v.y*=1.0-vun*smoothstep(0.30,0.62,nh_(p*0.035+vec2(0.2,t*1.5))*0.9+0.25*vun);
	float chan=smoothstep(HO.y+8.0,HO.y-26.0,p.y);vec3 xuong=mix(mix(toi,giua*mix(0.30,0.72,chan),smoothstep(0.16,0.62,v.x)),sang*mix(0.35,0.80,chan),smoothstep(0.66,0.98,v.x)),ruc=mix(mix(mau_vang*0.50,mau_vang,smoothstep(0.12,0.50,v.x)),vec3(0.66,0.66,0.34),smoothstep(0.62,0.98,v.x));
	mem=cong(mem,vec4(mix(giua,mau_vang,0.6*vg),0.6)*smoothstep(-9.0,0.0,v.z)*smoothstep(-9.0,0.0,v.z)*(0.18+0.75*vg)*che*ht);
	o=tren(vec4(vec3(0.0,0.03,0.0),0.9)*smoothstep(-2.4,0.0,v.z)*(1.0-vg)*0.8*che*ht,o);o=tren(vec4(mix(xuong,ruc,vg),1.0)*v.y*che*ht,o);
	vec4 kq=tren(net_chung(o,1.0,1.0,1.0),mem);
	// bọt: từng chùm tuôn ra nhiều phía, hạt nhỏ lẫn vòng bọt trắng
	float f=0.0,fw=0.0;for(float i=0.0;i<260.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float m=mod(i,7.0);vec2 dich=m<1.0?vec2(-30.0,-84.0):(m<2.0?vec2(0.0,-52.0):(m<3.0?vec2(-62.0,-32.0):(m<4.0?vec2(62.0,-22.0):(m<5.0?vec2(34.0,-40.0):vec2(0.0,30.0)))));
		float gg=i*2.39996,k=ra((t-0.24-0.07*z2.x)/0.40);vec2 toa=vec2(cos(gg),sin(gg))*pow(z.x,0.8)*(m<5.0?25.0:54.0)*vec2(1.0,m<5.0?0.9:0.62),a=p-mix(vec2(0.0,-8.0)+toa*0.35,dich+toa,k)-vec2(6.0*sin(gg+t*6.0)*t,-10.0*t);
		float to_=z2.y*z2.y,l=length(a),x=to_>0.62?exp(-pow((l-1.4-2.2*(to_-0.62))/0.75,2.0)):1.0-smoothstep(0.45,1.15,l/(1.0+1.1*to_));x*=(0.45+0.55*abs(sin(t*9.0+z.y*6.3)))*smoothstep(0.22+0.07*z2.x,0.28+0.07*z2.x,t);if(z.y>0.76)fw+=x;else f+=x;}
	float hb=(1.0-smoothstep(0.72,0.97,t))*bot_khi;kq=cong(kq,vec4(mix(giua,vec3(0.06,0.62,0.10),0.6),0.94)*min(f,1.0)*hb);kq=cong(kq,vec4(0.62,0.80,0.66,0.96)*min(fw,1.0)*hb);
	COLOR=cuoi(kq)*COLOR.a;
}
