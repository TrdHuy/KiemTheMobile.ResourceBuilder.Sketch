shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đất nứt thành hố, bàn tay xương lục trồi lên vươn cao, rực vàng rồi sụm xuống, bọt khí lục trắng bắn tung khắp nơi rồi hố mờ đi.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_tay : hint_range(50.0, 160.0, 1) = 128.0; // Tay cao
uniform float ban_kinh : hint_range(25.0, 80.0, 1) = 50.0; // Hố nứt rộng
uniform float ho_nut : hint_range(0.0, 2.0, 0.01) = 1.0; // Hố nứt
uniform float khoi_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói lục
uniform float bot_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Bọt khí
uniform float song_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Sóng đất

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.01, 0.08, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.08, 0.66, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(0.72, 1.0, 0.62); // Màu sáng
uniform vec3 mau_vang : source_color = vec3(0.92, 0.96, 0.18); // Màu tay rực
uniform vec3 mau_ho : source_color = vec3(0.05, 0.08, 0.07); // Màu hố
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// chùm tia sét từ gốc ra n hướng, mỗi tia có một nhánh con; dẹt theo k
float chum_set(vec2 p,float n,float R,float k,float hat){float f=99.0;for(float i=0.0;i<n;i+=1.0){vec2 z=bam(i*3.3+hat);float g=(i+z.x*0.7)/n*PI2,L=R*(0.55+0.45*z.y);vec2 u=vec2(cos(g),sin(g)*k),a=u*L*0.45,c=a+vec2(cos(g+0.7*(z.x<0.5?-1.0:1.0)),sin(g+0.7*(z.x<0.5?-1.0:1.0))*k)*L*0.42;f=min(f,min(tia_set_d(p,vec2(0.0),u*L,i+hat,4.0),tia_set_d(p,a,c,i+hat+40.0,3.0)+0.35));}return f;}
// khuôn cỡ `co_` đặt giữa gốc q: trả về sáng tối, độ phủ, khoảng cách tới mép (dương là bên trong)
vec3 vat_e(vec2 q,vec2 co_){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec3(0.0,0.0,-24.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y);return vec3(k.r,smoothstep(-0.6,0.7,d),d);
}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,46.0),d=c/vec2(1.0,0.62);float r=length(d),hien=smoothstep(-0.05,0.08,t),tat=1.0-smoothstep(0.82,1.0,t),n=may(p/8.0+vec2(0.0,t*3.0)),h=min_hat(p/1.7);vec4 o=vec4(0.0);
	// sóng đất loang
	float ks=ra((t-0.30)/0.45),Rs=ban_kinh*mix(0.9,1.75,ks);o=vec4(0.12,0.15,0.13,0.66)*(exp(-pow((r-Rs)/2.2,2.0))+0.32*(1.0-smoothstep(0.97,1.0,r/Rs)))*0.74*smoothstep(0.28,0.36,t)*(1.0-smoothstep(0.55,0.80,t))*song_dat;
	// hố: miệng lởm chởm, vết nứt tỏa
	float mep=ban_kinh*(0.74+0.10*min_hat(vec2(abs(atan(d.x,d.y))*5.0,3.0))),ho=1.0-smoothstep(mep-2.0,mep+1.0,r),e=99.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong);float g=(i+z.x*0.6)/18.0*PI2;vec2 u=vec2(cos(g),sin(g)*0.62);e=min(e,tia_set_d(c,u*ban_kinh*0.70,u*ban_kinh*(1.05+0.42*z.y),i+2.0,3.0));}
	float hh=hien*tat*ho_nut;o=tren(vec4(0.30,0.40,0.34,0.70)*exp(-pow((r-mep-1.2)/1.6,2.0))*0.80*hh,o);o=tren(vec4(0.34,0.44,0.38,0.6)*exp(-pow((e-1.6)/0.9,2.0))*0.22*hh,o);o=tren(vec4(0.02,0.035,0.03,0.95)*(1.0-smoothstep(0.3,1.3,e))*hh,o);o=tren(vec4(mix(mau_ho*0.5,mau_ho*2.4+giua*0.10,h*0.6+0.3*n),0.95)*ho*(0.80+0.2*h)*hh,o);
	// khói lục bốc
	vec2 q=p-vec2(0.0,mix(20.0,-26.0,ra(t/0.4)));o=cong(o,vec4(mix(toi,giua,0.75),0.66)*(1.0-smoothstep(0.2,1.0,length(q/vec2(0.72,1.1))/46.0+(0.5-n)*0.8))*0.62*smoothstep(0.0,0.12,t)*(1.0-smoothstep(0.42,0.66,t))*khoi_luc);
	// tay trồi rồi sụm
	float len=smoothstep(-0.04,0.13,t)*(1.0-0.62*smoothstep(0.28,0.46,t)),vg=smoothstep(0.20,0.28,t)*(1.0-smoothstep(0.38,0.48,t)),H=cao_tay*mix(1.0,0.90,smoothstep(0.2,0.4,t));vec2 b=p-vec2(0.0,54.0+H*0.5-H*(0.16+0.84*len)),cv=vec2(H*0.6,H);vec3 v=vat_e(b,cv);float sm=sqrt(max(1.0-pow(c.x/(ban_kinh*0.74),2.0),0.0))*ban_kinh*0.74*0.62,che=1.0-smoothstep(46.0+sm*0.55,46.0+sm*0.55+4.0,p.y),ht=hien*(1.0-smoothstep(0.38,0.54,t));
	o=cong(o,vec4(mix(giua,mau_vang,0.4*vg),0.6)*exp(-pow(min(v.z,0.0)/4.5,2.0))*step(v.z,0.0)*step(-23.0,v.z)*(0.40+0.5*vg)*che*ht);o=tren(vec4(0.01,0.05,0.02,0.95)*smoothstep(-1.8,-0.3,v.z)*(1.0-vg)*che*ht,o);o=tren(vec4(mix(tong(v.x*0.95-0.08,toi,giua*0.8,sang),mix(mau_vang,vec3(1.0,1.0,0.80),smoothstep(0.55,1.0,v.x)),vg),0.97)*v.y*che*ht,o);
	o=cong(o,vec4(giua,0.7)*exp(-dot(d,d)/(ban_kinh*ban_kinh*0.42))*0.72*smoothstep(0.16,0.28,t)*(1.0-smoothstep(0.40,0.58,t))*khoi_luc);
	// bọt khí: vòng nhỏ và hạt, tung lên
	float f=0.0,fw=0.0;for(float i=0.0;i<190.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float g=i*2.39996,s=ra((t-0.20)/0.42),nho=z2.y*z2.y;vec2 a=c-vec2(cos(g)*92.0*sqrt(z.x),-22.0+sin(g)*(sin(g)<0.0?106.0:44.0)*sqrt(z.x))*mix(0.12,1.0,s)-vec2(0.0,-8.0*t);float co=0.9+2.0*nho,l=length(a),x=mix(1.0-smoothstep(0.4,1.1,l/co),exp(-pow((l-co)/0.7,2.0)),step(0.62,nho))*(0.3+0.7*abs(sin(t*8.0+z2.x*6.3)));if(z.y>0.72)fw+=x;else f+=x;}
	float hb=smoothstep(0.22,0.32,t)*(1.0-smoothstep(0.70,0.94,t))*bot_khi;o=cong(o,vec4(giua*1.15,0.92)*min(f,1.0)*hb);o=cong(o,vec4(0.90,1.0,0.94,0.95)*min(fw,1.0)*hb);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
