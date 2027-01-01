shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đầu sư tử vàng hiện ra trong khói bụi, lớn dần và dâng lên, từ trừng mắt tới gầm hết cỡ. Tiếng gầm đẩy các màng sóng trong suốt ra phía trước
// và sóng âm xanh lan rộng bốn phía. Dưới đầu là cột sáng vàng chảy xuống, cuối chiêu đầu tan vào cột sáng.
// Khuôn là ba thế đầu xếp ngang: ngậm miệng, gầm gừ, gầm hết cỡ.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_dau : hint_range(50.0, 220.0, 1) = 128.0; // Đầu cao
uniform float do_ro : hint_range(0.0, 1.0, 0.01) = 0.94; // Độ rõ của đầu
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float cot_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột sáng
uniform float mang_song : hint_range(0.0, 2.0, 0.01) = 1.0; // Màng sóng trước
uniform float song_am : hint_range(0.0, 2.0, 0.01) = 1.0; // Sóng âm xanh
uniform float tam_song : hint_range(60.0, 260.0, 1) = 222.0; // Tầm sóng âm
uniform float khoi_bui : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói bụi
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.50, 0.20, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.76, 0.07); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.66); // Màu sáng
uniform vec3 mau_song : source_color = vec3(0.10, 0.46, 0.72); // Màu sóng âm
uniform vec3 mau_khoi : source_color = vec3(0.72, 0.71, 0.62); // Màu khói
group_uniforms;

// đầu ở thế k; q tính theo điểm của khuôn, gốc là tâm đầu. x là độ phủ, y là khối sáng tối
vec2 dau_(vec2 q,float k,float ti){
	vec2 tam=k<0.5?vec2(160.0,218.5):(k<1.5?vec2(500.5,218.5):vec2(843.0,218.5));float nua=k<0.5?160.0:(k<1.5?162.0:180.5);
	if(abs(q.x)>nua||abs(q.y)>214.0)return vec2(0.0);vec4 v=texture(vat,(tam+q)/vec2(textureSize(vat,0)));return vec2(smoothstep(-0.8,0.9,(v.g-0.5)*48.0*ti),v.r);}

void fragment(){
	vec2 p=diem(UV);vec4 o=vec4(0.0);
	float lon=mix(0.40,1.0,ra(t/0.34))*(1.0+0.05*smoothstep(0.30,0.60,t)),the=t<0.13?0.0:(t<0.25?1.0:2.0),gam=smoothstep(0.24,0.32,t)*(1.0-smoothstep(0.52,0.64,t));
	float hien=smoothstep(-0.05,0.10,t),tat=1.0-smoothstep(0.52,0.72,t),het=1.0-smoothstep(0.66,0.97,t),yd=mix(-14.0,-66.0,ra(t/0.55));
	vec2 run=vec2(sin(t*97.0),cos(t*83.0))*1.3*gam,d=p-vec2(0.0,yd)-run;
	// sóng âm xanh: dải rộng mềm, mép trong xé theo nhịp như cánh hoa
	if(song_am>0.0)for(float i=0.0;i<2.0;i+=1.0){float k=clamp((t-0.17-0.17*i)/0.66,0.0,1.0);if(k<=0.0||k>=1.0)continue;
		float R=tam_song*mix(0.26,1.08,ra(k)),x;vec2 q=(p-vec2(0.0,-44.0))/vec2(1.0,0.72);float r=length(q),g=atan(q.y,q.x),n=texture(nhieu,vec2(g*0.4775*2.0,0.3+k*0.35)).r;
		x=(R-r)/(tam_song*(0.20+0.10*k));float e=smoothstep(-0.03,0.16,x)*exp(-max(x,0.0)*1.55)*(0.62+0.20*cos(g*12.0)*smoothstep(0.2,0.9,x)+0.35*(n-0.5)),m=sin(3.1416*pow(k,0.62))*(1.0-0.42*i)*song_am;
		o=tren(vec4(mix(mau_song*0.75,mix(mau_song,vec3(0.75,0.95,1.0),0.45),smoothstep(0.45,0.95,e))*e,e*0.72)*min(m,1.3)*0.80,o);float vn=exp(-pow((R-r)/2.6,2.0))*(0.55+0.45*n);o=tren(vec4(mix(mau_song,vec3(0.72,0.95,1.0),0.55)*vn,vn*0.7)*min(m,1.3)*0.62,o);}
	// khói bụi cuộn quanh, nở chậm
	vec2 ck=p-vec2(0.0,mix(6.0,18.0,t));float n1=texture(nhieu,ck*0.0042+vec2(0.1,-t*0.16)).r,n2=texture(nhieu,ck*0.0092+vec2(-t*0.10,t*0.14)+n1*0.10).r,nk=n1*0.5+n2*0.5;
	if(khoi_bui>0.0){vec2 z=ck/(vec2(92.0,86.0)*mix(0.68,1.10,ra(t/0.7)));float m=exp(-pow(length(z),2.6)*1.2)*smoothstep(0.24,0.80,nk)*khoi_bui*hien*het;o=tren(vec4(mix(mau_khoi*0.70,vec3(0.96,0.95,0.88),smoothstep(0.45,0.72,nk)),1.0)*min(m*0.60,0.9),o);}
	// cột sáng vàng: các vệt dọc chảy từ đầu xuống
	if(cot_sang>0.0){float y=(p.y-yd)/118.0,be=mix(42.0,64.0,clamp(y,0.0,1.0))*lon,v1=texture(nhieu,vec2(p.x*0.014,p.y*0.0030-t*0.9)).r,v2=texture(nhieu,vec2(p.x*0.034+0.3,p.y*0.0065-t*1.5)).r,vs=v1*0.6+v2*0.4;
		float m=exp(-pow(abs(p.x)/be,2.4))*smoothstep(-0.10,0.28,y)*(1.0-smoothstep(0.72,1.36,y+(v1-0.5)*0.7)),e=m*(0.46+0.52*smoothstep(0.25,0.80,vs))*smoothstep(0.02,0.20,t)*het*cot_sang;
		o=tren(quang(e,toi,giua,sang,0.66),o);}
	// hào quang sau đầu, có tia toả khi gầm
	float S=cao_dau*lon/394.0;vec2 q=d/S;float l=length(d/vec2(1.0,1.06)),gd=atan(d.y,d.x),Rh=cao_dau*0.60*lon;
	if(hao_quang>0.0){float e=exp(-l*l/(Rh*Rh))*0.80,tia=pow(0.5+0.5*cos(gd*18.0+sin(gd*5.0)*2.0+t*6.0),3.0)*exp(-pow(l/(Rh*1.35),2.0))*smoothstep(Rh*0.55,Rh*0.95,l)*gam;o=tren(quang((e+tia*0.32)*hao_quang,toi,giua,sang,0.56)*hien*tat,o);}
	// đầu sư tử: lúc đầu cam sẫm, gầm thì rực vàng trắng; phần cằm và bờm dưới tan vào cột sáng
	vec2 a=dau_(q,the,S);float nt=texture(nhieu,d*0.014+0.2).r,tan=smoothstep(0.50,0.74,t)*1.15,con=mix(1.0,smoothstep(tan-0.30,tan+0.02,nt+0.10-d.y*0.0016),step(0.001,tan));
	float nong=smoothstep(0.02,0.30,t),e=clamp(a.y*mix(0.66,1.10,nong)+0.05*nong+0.08*gam,0.0,1.15);
	vec3 c=mix(mix(toi*mix(0.50,0.95,nong),giua,smoothstep(0.08,0.44,e)),sang,smoothstep(0.50,0.90,e));c=mix(c,vec3(0.86,0.36,0.03)*(0.25+e),(1.0-nong)*0.75);
	float duoi=1.0-0.75*smoothstep(0.20,0.46,d.y/(cao_dau*lon)),A=a.x*do_ro*duoi*hien*con*tat;
	o=tren(vec4(c*A,A*0.97),o);
	// màng sóng từ miệng đẩy ra: viền sáng, lòng trong, mép trước đậm hơn
	if(mang_song>0.0)for(float i=0.0;i<3.0;i+=1.0){float k=clamp((t-0.02-0.15*i)/0.62,0.0,1.0);if(k<=0.0||k>=1.0)continue;
		vec2 z=(p-vec2(0.0,mix(2.0,34.0,ra(k))+i*3.0))/(vec2(1.0,0.62)*mix(26.0,92.0,ra(k)));float r=length(z),n=texture(nhieu,z*0.16+vec2(i*0.37,t*0.3)).r,trong=smoothstep(0.35,1.0,r)*(1.0-smoothstep(0.985,1.02,r)),vn=exp(-pow((r-0.985)*mix(34.0,62.0,k),2.0));
		float m=sin(3.1416*pow(k,0.55))*mang_song,h=0.55+0.45*smoothstep(-0.9,0.9,-z.y);vec3 w=mix(mix(mau_song,vec3(1.0),0.78),sang,smoothstep(-0.3,0.8,z.y)*0.45);
		float e2=(pow(trong,2.2)*(0.22+0.40*n)+vn*0.72*h)*m;o=tren(vec4(w*e2,e2*0.72)*0.88,o);}
	// bụi sáng văng ra
	if(bui_sang>0.0){float b=0.0;for(float i=0.0;i<46.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong),z2=bam(i*5.1+9.0);float k=clamp((t-0.04-z2.x*0.34)/0.56,0.0,1.0),g=z.x*PI2;b+=dom(p-vec2(0.0,8.0)-vec2(cos(g),sin(g)*0.72)*mix(20.0,70.0+70.0*z.y,ra(k))-vec2(0.0,16.0*k*k),0.8+1.5*z2.y*z2.y)*sin(3.1416*k);}
		b=min(b*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*b,b*0.7));}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
