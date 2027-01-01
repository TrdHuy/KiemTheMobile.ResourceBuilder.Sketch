shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Kim quang hút vào tâm, tụ thành lõi sáng phóng sét mảnh, bung thành cầu sáng rồi dẹt ra và tan.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 62.0; // Bán kính lúc bung
uniform float so_tia : hint_range(4.0, 24.0, 1) = 14.0; // Số tia hút vào
uniform float dai_tia : hint_range(5.0, 50.0, 1) = 24.0; // Tia dài
uniform float co_loi : hint_range(6.0, 40.0, 0.5) = 15.0; // Cỡ lõi
uniform float so_set : hint_range(0.0, 10.0, 1) = 7.0; // Số tia sét
uniform float day_set : hint_range(0.2, 2.5, 0.01) = 0.55; // Sét dày
uniform float vo_cau : hint_range(0.0, 2.0, 0.01) = 1.0; // Vỏ cầu
uniform float canh_xoay : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh sáng xoay
uniform float hat_vun : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt vụn

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.70, 0.36, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.78, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.97, 0.62); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float r=length(p),R=ban_kinh;vec4 o=vec4(0.0);
	// 1. tia mảnh hai đầu nhọn lao vào tâm, mỗi tia lệch nhịp một chút
	float th=0.0;for(float i=0.0;i<24.0;i+=1.0){if(i>=so_tia||t>0.40)break;vec2 z=bam(i*3.7+hat_giong),z2=bam(i*5.3+2.0);float s=clamp((t+0.05-0.05*z.y)/0.31,0.0,1.0),g=(i+1.5*z.x)/so_tia*PI2;vec2 u=vec2(cos(g),sin(g)*0.95),n=vec2(-u.y,u.x);
		float xa=mix(R*(0.85+0.35*z2.x),2.0,s*s*0.6+s*0.4),L=dai_tia*(0.55+0.7*z2.y)*(1.0-0.45*s);float x=(dot(p,u)-xa)/(L*0.5),y=dot(p,n);float b=(1.0-x*x);if(b>0.0)th+=exp(-y*y/(0.35+1.6*b*b))*sqrt(b)*(1.0-muot(0.80,1.0,s))*muot(0.0,0.12,t+0.04)*(0.65+0.5*z2.x);}
	th=min(th,1.0);o=tren(vec4(mix(giua,sang,0.25+0.6*th)*th,th*0.9),o);
	// 2. cầu sáng: bung tròn rồi dẹt, vỏ rực, thân trong
	float c=clamp((t-0.50)/0.43,0.0,1.0);if(c>0.0&&vo_cau>0.0){float no=ra(c/0.85),mo=1.0-muot(0.74,1.0,c);vec2 k=vec2(mix(co_loi,R,no),mix(co_loi,R,no)*mix(1.0,0.78,muot(0.15,0.7,c)));float e=length(p/k),n=texture(nhieu,p*0.010+vec2(t*0.3,0.0)).r;
		float d=(e-1.0)*min(k.x,k.y),trong_=1.0-smoothstep(-1.0,0.8,d),vo=exp(-pow(min(d+3.0,0.0)/(k.x*0.20),2.0))*trong_;
		float a=(0.16+0.70*vo+0.22*(n-0.4))*trong_*mo*vo_cau;a=clamp(a,0.0,0.92);vec3 m=mix(mix(toi,giua,0.60+0.40*vo-0.42*c),sang,vo*vo*0.45*(1.0-c));o=tren(vec4(m*a,a*0.88),o);
		float ria=exp(-d*d/2.2)*mo*(1.0-0.55*c)*vo_cau*0.8;o=cong(o,vec4(mix(giua,sang,0.5)*ria,ria*0.7));float ng=exp(-max(d,0.0)*0.28)*step(0.0,d)*mo*0.32*vo_cau;o=tren(o,vec4(giua*ng,ng*0.5));
		// cánh sáng: ba mảng bầu dục xoay chồng nhau trong lòng cầu
		float cs=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 q=xoay(i*1.05+c*1.5+0.4)*p;float w=length(q/(vec2(0.62,0.40)*mix(vec2(co_loi*1.9),vec2(R*0.88),no)));w+=(n-0.5)*0.10;cs+=0.42*(1.0-smoothstep(0.86,1.0,w))+0.70*exp(-pow((w-0.95)*9.0,2.0));}
		cs=min(cs*canh_xoay,1.0)*mo*0.80;o=tren(vec4(mix(giua,sang,cs*0.8)*cs,cs*0.8),o);}
	// 3. lõi: nóng nhất lúc tụ xong, còn sót tới khi cầu tan
	float l=muot(0.22,0.34,t)*(1.0-muot(0.78,0.94,t)),cl=co_loi*(0.75+0.35*muot(0.26,0.5,t)),nl=texture(nhieu,p*0.03+vec2(t*1.3,t)).r;
	float ql=exp(-pow(r/(cl*(0.95+0.55*(nl-0.5))),2.0)*1.1)*l;o=tren(quang(min(ql*1.25,1.0),toi,giua,sang,0.95),o);float tr=exp(-r*r/(cl*cl*0.22))*l;o=cong(o,vec4(vec3(1.0,1.0,0.92)*tr,tr*0.9));
	// 4. sét mảnh từ lõi phóng ra, đổi dáng theo nhịp, có nhánh con
	float ls=muot(0.26,0.34,t)*(1.0-muot(0.84,0.93,t)),du=muot(0.92,0.94,t)*(1.0-muot(0.97,1.02,t));if(ls+du>0.0){float nhip=floor(t*11.0),d=99.0,d2=99.0,xa=mix(R*0.5,R*1.10,muot(0.28,0.44,t))*mix(1.0,0.50,muot(0.52,0.70,t));
		for(float i=0.0;i<10.0;i+=1.0){if(i>=so_set)break;vec2 z=bam(i*2.9+nhip*7.1+hat_giong),z2=bam(i*4.7+nhip*3.3+9.0);float g=(i+0.8*z.x)/so_set*PI2+nhip*0.7;vec2 b=vec2(cos(g),sin(g))*xa*(0.60+0.45*z.y),a=normalize(b)*3.0;d=min(d,tia_set_d(p,a,b,i+nhip*5.0,9.0));
			vec2 m=b*(0.45+0.2*z2.x);float gg=g+(z2.y>0.5?0.75:-0.75);d2=min(d2,tia_set_d(p,m,m+vec2(cos(gg),sin(gg))*xa*(0.22+0.2*z2.x),i+nhip*3.0+20.0,6.0));}
		float e=(1.0-smoothstep(day_set*0.4,day_set+0.8,d))+0.30*exp(-d*0.32),e2=((1.0-smoothstep(day_set*0.2,day_set*0.6+0.7,d2))*0.75+0.16*exp(-d2*0.4));e=min(max(e,e2),1.0)*max(ls,du);o=tren(vec4(mix(giua,mix(sang,vec3(1.0),0.55),e)*e,e*0.92),o);}
	// 5. hạt vụn
	float h=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+4.0),z2=bam(i*6.1+1.0);float s=clamp((t-0.30-0.12*z2.y)/0.55,0.0,1.0);vec2 q=p-vec2(cos(z.x*PI2),sin(z.x*PI2)*0.85)*mix(8.0,R*(0.55+0.55*z.y),ra(s));h+=dom(q,0.8+0.8*z2.x)*sin(s*3.1416);}
	h=min(h*hat_vun,1.0)*0.8;o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*h,h*0.7));
	COLOR=cuoi(net_chung(o,1.0,1.0,0.0))*COLOR.a;
}
