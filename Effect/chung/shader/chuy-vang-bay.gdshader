shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chùy vàng đầu tròn khía múi lao theo mũi nhọn, dựng như vật khối: bay lại gần thì mũi chĩa ra trước, bay ra xa thì cán ở trước, cán ngắn lại theo góc nhìn; hào quang vàng và sao chéo lấp lánh. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(8.0, 40.0, 1) = 16.0; // Đầu chùy to
uniform float dai_can : hint_range(10.0, 90.0, 1) = 45.0; // Cán dài
uniform float day_can : hint_range(1.0, 6.0, 0.1) = 2.3; // Cán dày
uniform float dai_mui : hint_range(3.0, 30.0, 1) = 11.0; // Mũi nhọn dài
uniform float goc_nhin : hint_range(15.0, 80.0, 1) = 46.0; // Góc nhìn từ trên xuống (độ)
uniform float so_mui : hint_range(4.0, 14.0, 1) = 8.0; // Số múi
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao
uniform float vet_bay : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt bay

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.50, 0.24, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.76, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.72); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// khúc trụ thuôn từ a tới b, bán kính ra rồi rb: x là độ phủ, y là vị trí ngang -1..1
vec2 khuc(vec2 p,vec2 a,vec2 b,float ra1,float rb){vec2 d=b-a;float k=clamp(dot(p-a,d)/max(dot(d,d),0.01),0.0,1.0),r=mix(ra1,rb,k);vec2 q=p-a-d*k;float s=length(q);return vec2(1.0-smoothstep(r-0.6,r+0.5,s),clamp(-q.y/max(r,0.3)*0.8-q.x/max(r,0.3)*0.3,-1.0,1.0));}
vec4 kim(vec2 k){return vec4(tong(clamp(0.60+0.42*k.y,0.0,1.0),toi,giua,sang),0.98)*k.x;}
// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV);float sn=sin(radians(goc_nhin)),cs=cos(radians(goc_nhin)),R=ban_kinh,nh=0.88+0.12*cos(t*PI2);
	// trục chùy trong hệ mắt nhìn: y xuống, z về phía người xem
	vec3 a=vec3(cos(huong),sin(huong)*sn,sin(huong)*cs),e1=vec3(-sin(huong),cos(huong)*sn,cos(huong)*cs),e2=vec3(0.0,-cs,sn);vec2 C=a.xy*(R*0.5+dai_can*0.36),mt=C+a.xy*(R*0.93),dm=C+a.xy*(R+dai_mui),gc=C-a.xy*(R*0.90),dc=C-a.xy*(R+dai_can);vec4 o=vec4(0.0);
	// hào quang ôm đầu và cán, vệt bay kéo sau
	vec2 d=p-C;float dk=doan(p,gc,dc);o=vec4(mix(toi,giua,0.75),0.72)*(0.74*exp(-pow(max(length(d)-R*0.7,0.0)/(R*0.78),1.5))+0.34*exp(-dk*dk/70.0))*nh*hao_quang;
	vec2 u=normalize(a.xy),vq=vec2(dot(d,u),dot(d,vec2(-u.y,u.x)));float ln=length(a.xy),f=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float k=fract(z.x+t),y0=(i-3.0)/3.0*R*0.92,x0=-(R*0.6+k*(dai_can+R)*0.9)*ln;f+=exp(-pow((vq.y-y0)/0.8,2.0))*smoothstep(x0-22.0*ln,x0,vq.x)*(1.0-smoothstep(x0+4.0,x0+9.0,vq.x))*sin(k*3.1416);}o=cong(o,vec4(giua,0.8)*min(f,1.0)*0.55*vet_bay);
	// ba phần: cán, đầu, mũi; phần nào gần người xem hơn thì vẽ sau
	vec4 can=kim(khuc(p,gc,dc,day_can,day_can*0.85));vec2 rg=p-dc;float lr=length(rg);can=tren(kim(vec2(1.0-smoothstep(0.6,1.5,abs(lr-day_can*1.25)-0.3),-rg.y/3.0)),can);can=tren(kim(khuc(p,gc,gc-a.xy*4.5,day_can*2.5,day_can*1.35)),can);
	vec4 mui_=tren(kim(khuc(p,mt+a.xy*2.0,dm,day_can*1.5,0.4)),kim(khuc(p,mt-a.xy*1.5,mt+a.xy*2.5,day_can*2.6,day_can*2.0)));
	vec4 dau=vec4(0.0);float l=length(d)/R;if(l<1.08){vec2 g=d/R;vec3 n=vec3(g,sqrt(max(1.0-l*l,0.0)));float w=dot(n,a),ph=atan(dot(n,e2),dot(n,e1))+t*PI2/so_mui,co=sqrt(max(1.0-w*w,0.0)),mu=abs(cos(ph*so_mui*0.5)),ra_=1.0-smoothstep(0.06,0.34,mu*(0.45+0.55*co)+0.02),vd=exp(-pow((abs(w)-0.80)/0.045,2.0)),dn=smoothstep(0.84,0.88,abs(w));
		float as=clamp(dot(n,normalize(vec3(-0.35,-0.70,0.62))),0.0,1.0),v=0.22+0.62*as+0.20*smoothstep(0.5,1.0,mu)*co;v=mix(v,v*0.42,ra_*(1.0-dn)*smoothstep(0.30,0.62,co));v=mix(v,0.30+0.60*as,dn);v+=vd*0.34*(0.5+as);vec3 m=tong(clamp(v,0.0,1.0),toi,giua,sang);m=mix(m,toi*0.8,smoothstep(0.86,1.0,l)*0.55);dau=vec4(m,0.99)*(1.0-smoothstep(1.0-0.5/R,1.0+0.6/R,l));dau=cong(dau,vec4(1.0,1.0,0.90,0.9)*pow(as,14.0)*0.85*step(l,1.0));}
	if(a.z>0.001){o=tren(can,o);o=tren(dau,o);o=tren(mui_,o);}else{o=tren(mui_,o);o=tren(dau,o);o=tren(can,o);}
	// sao chéo lấp lánh trên đầu và cán
	float s=0.0;for(float i=0.0;i<13.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+5.0),z2=bam(i*4.3+3.0);float g=i*2.39996;vec2 q=i<9.0?C+vec2(cos(g),sin(g))*R*(0.25+0.85*z.x):mix(gc,dc,z.x);s+=sao4(xoay(0.7854)*(p-q),0.8,2.0+5.5*z2.x)*pow(abs(sin(t*3.1416+z2.y*3.1416)),2.0);}o=cong(o,vec4(1.0,0.98,0.78,0.95)*min(s,1.0)*0.9*sao);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
