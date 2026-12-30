shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Trận đồ bát quái nằm trên đất: vòng quẻ, thái cực ở giữa, cột sáng, tia sét, sao và cầu sáng. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 150.0, 1) = 62.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.68; // Độ nghiêng
uniform float buoc_quay : hint_range(0.0, 16.0, 1) = 1.0; // Số lần quay 45 độ
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 1.0; // Hiện rồi tắt
uniform float no_ra : hint_range(0.0, 1.0, 0.01) = 0.35; // Nở ra
uniform float vong_que : hint_range(0.0, 1.5, 0.01) = 1.0; // Vòng quẻ
uniform float nen_sang : hint_range(0.0, 2.0, 0.01) = 0.6; // Nền sáng
uniform float co_thai_cuc : hint_range(0.0, 0.8, 0.01) = 0.0; // Cỡ thái cực
uniform float nang_thai_cuc : hint_range(0.0, 150.0, 1) = 0.0; // Nâng thái cực
uniform float cot_sang : hint_range(0.0, 2.0, 0.01) = 0.0; // Cột sáng
uniform float cao_cot : hint_range(20.0, 200.0, 1) = 110.0; // Chiều cao cột sáng
uniform float set_dat : hint_range(0.0, 1.5, 0.01) = 0.0; // Tia sét tỏa xuống
uniform float set_troi : hint_range(0.0, 1.5, 0.01) = 0.0; // Tia sét từ trời
uniform float sao : hint_range(0.0, 1.5, 0.01) = 0.0; // Sao lấp lánh
uniform float cau_sang : hint_range(0.0, 1.5, 0.01) = 0.0; // Cầu sáng quanh viền
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.0; // Bụi sáng
uniform float vo_vun : hint_range(0.0, 1.0, 0.01) = 0.0; // Vỡ vụn cuối lượt
uniform float la_bua : hint_range(0.0, 1.5, 0.01) = 0.0; // Lá bùa quanh vòng
uniform float cao_bua : hint_range(16.0, 70.0, 1) = 40.0; // Chiều cao lá bùa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.22, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.62, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.76, 0.95, 1.0); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV); float env=mix(1.0,bien(0.16,0.66),vao_ra);
	float R=ban_kinh*mix(1.0,mix(1.0-no_ra,1.0,ra(t/0.35)),vao_ra);
	vec2 q=p/vec2(1.0,nghieng); float r=length(q); vec2 k=xoay(-buoc_quay*PI2/8.0*t)*q;
	vec4 o=vec4(0.0);
	// nền và quầng
	float nh=texture(nhieu,q*0.006+vong(0.08)).r; float n0=(1.0-smoothstep(0.0,R*1.25,r))*(0.55+0.9*nh);
	o=quang(n0*nen_sang*0.75,toi,giua,sang,0.50);
	float vo=vo_vun*muot(0.40,0.95,t)*vao_ra; vec2 kv=k+(vec2(texture(nhieu,k*0.013+hat_giong).r,texture(nhieu,k*0.013+0.43).g)-0.5)*vo*60.0;
	float con=mix(1.0,smoothstep(vo*1.1-0.25,vo*1.1,texture(nhieu,k*0.021+0.2).r),step(0.001,vo));
	// vòng quẻ và hai viền bát giác
	float day=R*0.020+0.35, d=min(abs(bat_giac(kv,R*0.97)),abs(bat_giac(kv,R*0.60))+0.4);
	vec4 vg=net_sang(d,day,toi,giua,sang,1.0); vg=tren(net_sang(que(kv,R*0.785,R*0.27),0.0,toi,giua,sang,1.0),vg);
	o=tren(vg*vong_que*con,o);
	// bụi sáng bốc quanh vòng
	if(bui_sang>0.0){float b=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong*17.0),z2=bam(i*5.1+4.0);float g=z.x*PI2,s=fract(z2.x+t*mix(1.0,0.9,vao_ra));vec2 c=vec2(cos(g),sin(g)*nghieng)*R*(0.45+0.6*z.y)-vec2(0.0,s*(18.0+34.0*z2.y));b+=dom(p-c,1.3+1.5*z2.y)*sin(s*3.1416);}
		b=min(b*bui_sang,1.0);o=cong(o,vec4(sang*b,b*0.6));}
	// thái cực ở giữa, có thể bay lên
	if(co_thai_cuc>0.0){float len=nang_thai_cuc*ra((t-0.25)/0.55),l=clamp(len/max(nang_thai_cuc,1.0),0.0,1.0),RT=R*co_thai_cuc;vec2 c=(p+vec2(0.0,len))/vec2(1.0,mix(nghieng,1.0,l*0.9));
		float hienT=mix(1.0,muot(0.15,0.40,t),step(1.0,nang_thai_cuc)); float hq=exp(-max(length(c)-RT,0.0)/(RT*0.32))*0.6; o=tren(vec4(giua*hq,hq*0.5)*hienT,o);
		o=tren(dia_thai_cuc(xoay(-buoc_quay*PI2/8.0*t*vao_ra)*c,RT,0.9,toi,giua,sang)*hienT,o);
		o=tren(net_sang(abs(length(c)-RT),0.8,toi,giua,sang,0.9)*hienT,o);}
	// cầu sáng quanh viền, năm quả, xoay một phần năm vòng thì trùng
	if(cau_sang>0.0){for(float i=0.0;i<5.0;i+=1.0){float g=(i+t)*PI2/5.0;vec2 c=vec2(cos(g),sin(g)*nghieng)*R*0.93;float z=length(p-c)/(R*0.17);float qd=1.0-smoothstep(0.86,1.02,z);
		vec4 b=vec4(tong(0.30+0.45*smoothstep(0.2,0.95,z)+0.45*(1.0-smoothstep(0.0,0.42,length((p-c)/(R*0.17)-vec2(0.34,-0.38)))),toi,giua,sang)*qd,qd)*0.62;float qc=exp(-z*z*0.7)*cau_sang;o=cong(o,vec4(giua*qc*0.4,qc*0.12));o=tren(b*min(cau_sang,1.0),o);}}
	// cột sáng: các tia mảnh dựng từ mặt đất
	if(cot_sang>0.0){float x=p.x/(R*0.92),day_=sqrt(max(0.0,1.0-x*x)); float s=0.0;
		for(float i=0.0;i<17.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong*7.0),z2=bam(i*1.7+9.0);float cx=(i+z.x*0.8-8.4)/8.6*R*0.90;float sau=sqrt(max(0.0,1.0-pow(cx/(R*0.92),2.0)))*R*nghieng*(z.y*2.0-1.0)*0.9;float h=(sau-p.y)/(cao_cot*(0.55+0.45*z2.x)*mix(1.0,ra(t/0.3),vao_ra));
			float nhay=mix(0.75+0.25*sin(PI2*(t+z2.y)),1.0,vao_ra);s+=exp(-pow((p.x-cx)/(0.8+z2.y),2.0))*smoothstep(-0.02,0.05,h)*pow(max(1.0-h,0.0),1.3)*nhay;}
		s=min(s*cot_sang,1.0);o=cong(o,vec4(mix(giua,sang,0.6)*s*0.85,s*0.42));}
	// lá bùa đứng quanh vòng, sáu lá, xoay một phần sáu vòng thì trùng
	if(la_bua>0.0){vec4 sau=vec4(0.0),tr=vec4(0.0);for(float i=0.0;i<6.0;i+=1.0){float g=(i+t+0.25)*PI2/6.0;vec2 c=vec2(cos(g),sin(g)*nghieng)*R*0.90-vec2(0.0,cao_bua*0.35),v=vec2(-sin(g),cos(g)*nghieng);float ng=max(abs(v.x),0.10)*sign(v.x+0.0001),x=(p.x-c.x)/ng,y=p.y-c.y-v.y/v.x*(p.x-c.x)*step(0.10,abs(v.x)),w=cao_bua*0.36;
			vec2 e=vec2(x,y);float d=hop(e,vec2(w,cao_bua*0.5)),b=1.0-smoothstep(-0.6,0.6,d*max(abs(ng),0.35)),vi=(1.0-smoothstep(0.7,1.7,abs(d+2.2)*max(abs(ng),0.45)));
			// nét chữ bùa: vài nét ngang, một nét dọc và vòng tròn
			float yb=e.y/cao_bua,ch=abs(hop(e+vec2(0.0,cao_bua*0.17),vec2(w*0.50,cao_bua*0.10)));   // ấn vuông
			ch=min(ch,min(hop(e+vec2(0.0,cao_bua*0.17),vec2(w*0.16,cao_bua*0.02)),hop(e+vec2(0.0,cao_bua*0.36),vec2(w*0.62,0.3))));
			ch=min(ch,max(abs(e.x-w*0.42*(abs(fract(yb*5.0)*2.0-1.0)*2.0-1.0))*0.62,max(-0.02-yb,yb-0.40)*cao_bua));   // nét gấp khúc chạy xuống
			float net_=1.0-smoothstep(0.5,1.5,ch*max(abs(ng),0.5)),soi=0.55+0.45*sin(g);vec4 la=vec4(tong(0.30+0.28*soi,toi,giua,sang)*b,b)*0.66;la=tren(vec4(mix(sang,vec3(1.0),0.4)*max(vi,net_)*b,max(vi,net_)*b)*0.95,la)*(0.60+0.40*soi);
			float qb=exp(-max(d,0.0)/4.5)*0.25;la=tren(la,vec4(giua*qb,qb*0.4));if(sin(g)>0.0)tr=tren(la,tr);else sau=tren(la,sau);}
		float hb=mix(1.0,bien(0.22,0.70),vao_ra);o=tren(sau*hb*min(la_bua,1.0),o);o=tren(tr*hb*min(la_bua,1.0),o);}
	// tia sét
	float pha=floor(t*7.0); vec2 dinh=vec2(0.0,-R*0.45-nang_thai_cuc*ra((t-0.25)/0.55)*step(0.001,co_thai_cuc));
	if(set_dat>0.0){float d1=99.0;for(float i=0.0;i<4.0;i+=1.0){vec2 z=bam(i*2.9+pha*5.3+hat_giong);float g=PI2*(0.10+i*0.133+z.x*0.06);d1=min(d1,tia_set_d(p,dinh,vec2(cos(g),sin(g)*nghieng)*R*(0.95+0.2*z.y),i+pha*4.0,12.0));}
		o=tren(net_sang(d1,1.7,toi,giua,sang,1.0)*min(set_dat,1.0)*bien(0.25,0.75),o);}
	if(set_troi>0.0){float d2=99.0;for(float i=0.0;i<3.0;i+=1.0){vec2 z=bam(i*4.1+pha*3.7+hat_giong);d2=min(d2,tia_set_d(p,vec2((i-1.0)*R*0.62+(z.x-0.5)*20.0,-R*1.95),vec2((i-1.0)*R*0.30,(z.y-0.3)*R*0.2),i+pha*3.0,13.0));}
		float ch=(1.0-muot(0.42,0.62,t))*muot(0.05,0.14,t);o=tren(net_sang(d2,1.8,toi,giua,sang,1.0)*ch*min(set_troi,1.0),o);
		float lo=exp(-dot(q,q)/(R*R*0.22))*ch;o=tren(vec4(mix(giua,vec3(1.0),0.75)*lo*0.9,lo*0.7),o);}
	// sao: bảy ngôi, mỗi ngôi nhấp nháy một nhịp
	if(sao>0.0){float s=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*6.1+2.0);vec2 c=vec2(z.x-0.5,(z.y-0.5)*nghieng)*R*0.95;vec2 e=abs(p-c);float n1=pow(0.5+0.5*sin(PI2*(t+z.x*3.0)),2.0);s+=(exp(-dot(e,e)*0.35)+0.9*exp(-e.x*0.9-e.y*0.10)+0.9*exp(-e.y*0.9-e.x*0.10))*(0.25+0.75*n1);}
		s=min(s*sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.6)*s,s*0.75));}
	COLOR=cuoi(o*env)*COLOR.a;
}
