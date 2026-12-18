unit CalcPlot;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Math, CalcCore;
const PlotOutputPrefix=#1+'svg:';
 PlotColorNames:array[0..6] of string=('blue','red','green','black','magenta','cyan','yellow');
 PlotStyleNames:array[0..4] of string=('-','--',':','-.','none');
type
 TPlotCurve=record X,Y:TQuantity; Color,Style,Marker,FillColor:string; Width,FaceAlpha,MarkerSize:Double; Filled:Boolean; DisplayName,MarkerFace:string end;
 TCalcPlot=class
 private
  Curves:array of TPlotCurve;
  XUnit,YUnit:TQuantity; XScale,YScale:Double;
  Caption,XLabel,YLabel,XUnitName,YUnitName,LegendPosition:string; Grid,Hold,LogX,LogY,PolarAxes,ReverseY,EqualAxes,LegendVisible,ColorBar:Boolean;
  LimitX,LimitY:TQuantity; ManualX,ManualY:Boolean; ImageWidth,ImageHeight:Double;
  ColorMin,ColorMax:Double; ColorUnit:string;
  procedure CheckCancelled;
  procedure Reset;
  function AdvancedCommand(const Name,Body:string; Engine:TCalcEngine):Boolean;
  procedure Add(X,Y:TQuantity; const Color,Style,Marker:string; Width:Double);
 public
  NewFigure:Boolean; Cancel:TThread;
  constructor Create;
  function Command(const S:string; Engine:TCalcEngine):Boolean;
  function SVG:string;
  function HasCurves:Boolean;
 end;
function SplitArguments(const S:string):TStringList;
function StringArgument(const S:string):string;
function IsPlotDataCommand(const Name:string):Boolean;
function IsPlotCommand(const Name:string):Boolean;
function PlotCommandName(const S:string):string;
function PlotColorHex(const S:string):string;
implementation
uses StrUtils;
function PlotCommandName(const S:string):string;
var T,N,Tail:string; I,J,Depth:Integer; Q:Char;
begin
 Result:=''; T:=Trim(S); if EndsStr(';',T) then T:=Trim(Copy(T,1,Length(T)-1));
 I:=1; while (I<=Length(T)) and (T[I] in ['a'..'z','A'..'Z','0'..'9','_']) do Inc(I);
 N:=LowerCase(Copy(T,1,I-1)); if not IsPlotCommand(N) then Exit;
 Tail:=Trim(Copy(T,I,MaxInt));
 if (Tail<>'') and (Tail[1]='(') then begin
 Depth:=0; Q:=#0; J:=1;
 while J<=Length(Tail) do begin
 if Q<>#0 then begin if Tail[J]=Q then begin if (J<Length(Tail)) and (Tail[J+1]=Q) then Inc(J) else Q:=#0 end end
 else if (Tail[J]=chr(39)) and (J>1) and (Tail[J-1] in ['a'..'z','A'..'Z','0'..'9','_',')',']','.',chr(39)]) then begin end
 else if Tail[J] in ['"',chr(39)] then Q:=Tail[J]
 else if Tail[J]='(' then Inc(Depth)
 else if Tail[J]=')' then begin Dec(Depth); if Depth=0 then begin if Trim(Copy(Tail,J+1,MaxInt))='' then Result:=N; Exit end end;
 Inc(J);
 end;
 // An unfinished invocation still belongs to the plot validator.
 Result:=N; Exit;
 end;
 if ((N='figure') and (Tail='')) or (AnsiMatchStr(N,['grid','hold','colorbar']) and AnsiMatchStr(LowerCase(Tail),['','on','off'])) then Result:=N
 else if AnsiMatchStr(N,['title','xlabel','ylabel','xunit','yunit','axis','xscale','yscale','legend']) and (Tail<>'') and (Tail[1] in ['"',chr(39)]) then Result:=N;
end;
function SplitArguments(const S:string):TStringList;
var I,Start,Depth:Integer; Q:Char;
begin
 Result:=TStringList.Create; Start:=1; Depth:=0; Q:=#0; I:=1;
 try
 while I<=Length(S) do begin
 if Q<>#0 then begin if S[I]=Q then begin if (I<Length(S)) and (S[I+1]=Q) then Inc(I) else Q:=#0 end end
 else if (S[I]=chr(39)) and (I>1) and (S[I-1] in ['a'..'z','A'..'Z','0'..'9','_',')',']','.' ,chr(39)]) then begin end
 else if S[I] in ['"',chr(39)] then Q:=S[I]
 else if S[I] in ['(','['] then Inc(Depth)
 else if S[I] in [')',']'] then Dec(Depth)
 else if (S[I]=',') and (Depth=0) then begin Result.Add(Trim(Copy(S,Start,I-Start))); Start:=I+1 end;
 Inc(I);
 end;
 if (Q<>#0) or (Depth<>0) then raise Exception.Create('Unbalanced command arguments');
 if Trim(S)<>'' then Result.Add(Trim(Copy(S,Start,MaxInt)));
 except Result.Free; raise end;
end;
function StringArgument(const S:string):string;
var Q:Char;
begin
 if (Length(S)<2) or not (S[1] in ['"',chr(39)]) or (S[Length(S)]<>S[1]) then raise Exception.Create('Expected a quoted string');
 Q:=S[1]; Result:=StringReplace(Copy(S,2,Length(S)-2),Q+Q,Q,[rfReplaceAll]);
end;
function Xml(const S:string):string;
begin Result:=StringReplace(StringReplace(StringReplace(StringReplace(S,'&','&amp;',[rfReplaceAll]),'<','&lt;',[rfReplaceAll]),'>','&gt;',[rfReplaceAll]),'"','&quot;',[rfReplaceAll]) end;
function ColorName(const S:string):string;
var P:Integer;
begin
 case LowerCase(S) of
 'r','red':Result:='#d62728'; 'g','green':Result:='#228833'; 'b','blue':Result:='#1765b3';
 'k','black':Result:='#111111'; 'm','magenta':Result:='#aa33aa'; 'c','cyan':Result:='#009999'; 'y','yellow':Result:='#c09000';
 'w','white':Result:='#ffffff'; 'gray','grey':Result:='#808080'; 'orange':Result:='#e68613';
 else begin Result:=S; if (Length(S)<>7) or (S[1]<>'#') then raise Exception.Create('Use a named color or #RRGGBB'); for P:=2 to 7 do if not (S[P] in ['0'..'9','a'..'f','A'..'F']) then raise Exception.Create('Invalid hexadecimal color') end end;
end;
function PlotColorHex(const S:string):string;
begin Result:=ColorName(S) end;
function TCalcPlot.HasCurves:Boolean;
begin Result:=Length(Curves)>0 end;
procedure TCalcPlot.Add(X,Y:TQuantity; const Color,Style,Marker:string; Width:Double);
var I,N:Integer;
begin
 CheckCancelled; RequireReal(X); RequireReal(Y);
 if not X.IsVector or not Y.IsVector or (X.Rows>1) and (X.Cols>1) or (Y.Rows>1) and (Y.Cols>1) then raise Exception.Create('Plot data must be vectors');
 N:=Length(X.Items); if (N<>Length(Y.Items)) or (N<1) then raise Exception.Create('Plot vectors must have the same non-zero length');
 if not HasCurves then begin XUnit:=X; YUnit:=Y end else if not Compatible(X,XUnit) or not Compatible(Y,YUnit) then raise Exception.Create('Plot series require compatible axis dimensions');
 if (Width<=0) or (Width>20) then raise Exception.Create('Line width must be between 0 and 20');
 I:=Length(Curves); if I>=50000 then raise Exception.Create('Plot geometry limit is 50000 primitives'); SetLength(Curves,I+1);
 Curves[I].X:=X; Curves[I].Y:=Y; Curves[I].Color:=ColorName(Color); Curves[I].Style:=Style; Curves[I].Marker:=Marker; Curves[I].Width:=Width; Curves[I].MarkerSize:=6; Curves[I].FaceAlpha:=1; Curves[I].MarkerFace:='white';
end;
{$I calcplotcommands.inc}
function TCalcPlot.Command(const S:string; Engine:TCalcEngine):Boolean;
var N,B:string; P:Integer;
begin
 NewFigure:=False; N:=PlotCommandName(S); if N='' then Exit(False);
 if Engine.HasVariable(Copy(Trim(S),1,Length(N))) then Exit(False); P:=Pos('(',S);
 if (P>0) and (LowerCase(Trim(Copy(S,1,P-1)))=N) then begin
 if S[Length(S)]<>')' then raise Exception.Create('Missing command parenthesis'); B:=Copy(S,P+1,Length(S)-P-1);
 end else B:=Trim(Copy(Trim(S),Length(N)+1,MaxInt));
 Result:=AdvancedCommand(N,B,Engine);
end;
function TCalcPlot.SVG:string;
var XMin,XMax,YMin,YMax,DX,DY,X,Y,PH,Bottom,Ratio,Size,LegendX,LegendY,RadialMax,CX,CY,R:Double; I,J,L:Integer; Points,Dash,XL,YL,Shape,Face:string;
 function Tick(V:Double):string;
 var F:TFormatSettings;
 begin F:=DefaultFormatSettings; F.DecimalSeparator:='.'; Result:=FloatToStrF(V,ffGeneral,4,0,F) end;
 function TX(V:Double):Double;
 begin if LogX then begin if V<=0 then raise Exception.Create('Logarithmic X-axis requires positive values'); Result:=Log10(V) end else Result:=V end;
 function TY(V:Double):Double;
 begin if LogY then begin if V<=0 then raise Exception.Create('Logarithmic Y-axis requires positive values'); Result:=Log10(V) end else Result:=V end;
 function SX(V:Double):string; begin Result:=Num(100+(TX(V)-XMin)/DX*550) end;
 function SY(V:Double):string; begin if ReverseY then Result:=Num(60+(TY(V)-YMin)/DY*PH) else Result:=Num(Bottom-(TY(V)-YMin)/DY*PH) end;
 function Text(A,B:Double; const Value,Extra:string):string;
 begin Result:='<text x="'+Num(A)+'" y="'+Num(B)+'" '+Extra+'>'+Xml(Value)+'</text>' end;
 procedure Limits(const Limit:TQuantity; const Units:TQuantity; Scale:Double; IsX:Boolean);
 var A,B:Double;
 begin
 if Compatible(Limit,Scalar(0)) then begin A:=Limit.Items[0].V; B:=Limit.Items[1].V end
 else begin if not Compatible(Limit,Units) then raise Exception.Create('Axis limits have incompatible units'); A:=Limit.Items[0].V/Scale; B:=Limit.Items[1].V/Scale end;
 if IsX then begin XMin:=TX(A); XMax:=TX(B) end else begin YMin:=TY(A); YMax:=TY(B) end;
 end;
 procedure AxisTicks(Horizontal:Boolean);
 var A,B,Step,Factor,Value,Position,Shown:Double; Count:Integer; Logarithmic:Boolean;
 begin
 if Horizontal then begin A:=XMin; B:=XMax; Logarithmic:=LogX end else begin A:=YMin; B:=YMax; Logarithmic:=LogY end;
 Step:=(B-A)/5;
 if Logarithmic and (B-A>=1) then Step:=Max(1,Ceil(Step))
 else begin Factor:=Power(10,Floor(Log10(Step))); Step/=Factor; if Step<=1 then Step:=1 else if Step<=2 then Step:=2 else if Step<=2.5 then Step:=2.5 else if Step<=5 then Step:=5 else Step:=10; Step*=Factor end;
 Value:=Ceil(A/Step-1e-10)*Step; Count:=0;
 while (Value<=B+Step*1e-9) and (Count<100) do begin
 if Abs(Value)<Step*1e-10 then Value:=0; Shown:=Value; if Logarithmic then Shown:=Power(10,Value);
 if Horizontal then begin Position:=100+(Value-XMin)/DX*550;
 if Grid then Result+='<path d="M'+Num(Position)+' 60V'+Num(Bottom)+'" stroke="#dce3ea" fill="none"/>';
 Result+=Text(Position,Bottom+21,Tick(Shown),'text-anchor="middle"');
 end else begin Position:=Bottom-(Value-YMin)/DY*PH; if ReverseY then Position:=60+(Value-YMin)/DY*PH;
 if Grid then Result+='<path d="M100 '+Num(Position)+'H650" stroke="#dce3ea" fill="none"/>';
 Result+=Text(90,Position+4,Tick(Shown),'text-anchor="end"');
 end;
 Value+=Step; Inc(Count);
 end;
 end;
 function MarkerShape(const C:TPlotCurve; A,B:Double):string;
 var R:Double; P:string;
 begin
 R:=C.MarkerSize/2; Face:=C.MarkerFace; if Face<>'none' then Face:=ColorName(Face);
 Shape:=' fill="'+Face+'" stroke="'+C.Color+'" stroke-width="'+Num(C.Width)+'"/>';
 case C.Marker of
 'o','.':begin if C.Marker='.' then R:=Max(1,R/2); Result:='<circle cx="'+Num(A)+'" cy="'+Num(B)+'" r="'+Num(R)+'"'+Shape end;
 's':Result:='<rect x="'+Num(A-R)+'" y="'+Num(B-R)+'" width="'+Num(2*R)+'" height="'+Num(2*R)+'"'+Shape;
 else begin
 P:=''; case C.Marker of
 'd':P:=Num(A)+' '+Num(B-R)+' L'+Num(A+R)+' '+Num(B)+' L'+Num(A)+' '+Num(B+R)+' L'+Num(A-R)+' '+Num(B)+' Z';
 '^':P:=Num(A)+' '+Num(B-R)+' L'+Num(A+R)+' '+Num(B+R)+' L'+Num(A-R)+' '+Num(B+R)+' Z';
 'v':P:=Num(A)+' '+Num(B+R)+' L'+Num(A+R)+' '+Num(B-R)+' L'+Num(A-R)+' '+Num(B-R)+' Z';
 '>':P:=Num(A+R)+' '+Num(B)+' L'+Num(A-R)+' '+Num(B-R)+' L'+Num(A-R)+' '+Num(B+R)+' Z';
 '<':P:=Num(A-R)+' '+Num(B)+' L'+Num(A+R)+' '+Num(B-R)+' L'+Num(A+R)+' '+Num(B+R)+' Z';
 'x','*':P:=Num(A-R)+' '+Num(B-R)+' L'+Num(A+R)+' '+Num(B+R)+' M'+Num(A-R)+' '+Num(B+R)+' L'+Num(A+R)+' '+Num(B-R);
 end;
 if (C.Marker='+') or (C.Marker='*') then P+=' M'+Num(A-R)+' '+Num(B)+' H'+Num(A+R)+' M'+Num(A)+' '+Num(B-R)+' V'+Num(B+R);
 Result:='<path d="M'+P+'"'+Shape;
 end end;
 end;
begin
 if not HasCurves then Exit(''); PH:=Max(80,ImageHeight/ImageWidth*700-140); Bottom:=60+PH;
 XMin:=Infinity; XMax:=-Infinity; YMin:=Infinity; YMax:=-Infinity;
 for I:=0 to High(Curves) do for J:=0 to High(Curves[I].X.Items) do begin
 if J mod 256=0 then CheckCancelled; X:=TX(Curves[I].X.Items[J].V/XScale); Y:=TY(Curves[I].Y.Items[J].V/YScale); XMin:=Min(XMin,X); XMax:=Max(XMax,X); YMin:=Min(YMin,Y); YMax:=Max(YMax,Y) end;
 RadialMax:=Max(Max(Abs(XMin),Abs(XMax)),Max(Abs(YMin),Abs(YMax))); if PolarAxes then begin if RadialMax=0 then RadialMax:=1; XMin:=-RadialMax; XMax:=RadialMax; YMin:=-RadialMax; YMax:=RadialMax end;
 if XMin=XMax then begin XMin-=0.5; XMax+=0.5 end; if YMin=YMax then begin YMin-=0.5; YMax+=0.5 end;
 DX:=(XMax-XMin)*0.02; if not ManualX then begin XMin-=DX; XMax+=DX end;
 DY:=(YMax-YMin)*0.05; YMin-=DY; YMax+=DY;
 if ManualX then Limits(LimitX,XUnit,XScale,True); if ManualY then Limits(LimitY,YUnit,YScale,False);
 if EqualAxes and not ManualX and not ManualY then begin
 Ratio:=(XMax-XMin)/550-(YMax-YMin)/PH;
 if Ratio>0 then begin DY:=((XMax-XMin)*PH/550-(YMax-YMin))/2; YMin-=DY; YMax+=DY end
 else begin DX:=((YMax-YMin)*550/PH-(XMax-XMin))/2; XMin-=DX; XMax+=DX end;
 end;
 if EqualAxes and (ManualX or ManualY) then begin PH:=(YMax-YMin)/(XMax-XMin)*550; Bottom:=60+PH end;
 DX:=XMax-XMin; DY:=YMax-YMin;
 if IsNan(DX) or IsInfinite(DX) or IsNan(DY) or IsInfinite(DY) or (DX<=0) or (DY<=0) then raise Exception.Create('Plot range exceeds floating-point limits');
 Result:='<svg xmlns="http://www.w3.org/2000/svg" width="'+Num(ImageWidth)+'" height="'+Num(ImageHeight)+'" viewBox="0 0 700 '+Num(PH+140)+'"><rect width="700" height="'+Num(PH+140)+'" fill="white"/><defs><clipPath id="plot-clip"><rect x="100" y="60" width="550" height="'+Num(PH)+'"/></clipPath></defs><g font-family="DejaVu Sans" font-size="12" fill="#253342">';
 Result+=Text(365,28,Caption,'text-anchor="middle" font-size="17"');
 Result+='<g clip-path="url(#plot-clip)">';
 for I:=0 to High(Curves) do if Curves[I].Filled then begin
 Points:=''; for J:=0 to High(Curves[I].X.Items) do begin if J mod 256=0 then CheckCancelled; Points+=SX(Curves[I].X.Items[J].V/XScale)+','+SY(Curves[I].Y.Items[J].V/YScale)+' ' end;
 Result+='<polygon fill="'+Curves[I].FillColor+'" fill-opacity="'+Num(Curves[I].FaceAlpha)+'" stroke="none" points="'+Points+'"/>';
 end; Result+='</g>';
 if not PolarAxes then begin AxisTicks(True); AxisTicks(False) end;
 if PolarAxes then begin
 CX:=100+(0-XMin)/DX*550; CY:=Bottom-(0-YMin)/DY*PH;
 for I:=1 to 5 do begin R:=RadialMax*I/5/DY*PH;
 if Grid then Result+='<circle cx="'+Num(CX)+'" cy="'+Num(CY)+'" r="'+Num(R)+'" fill="none" stroke="#dce3ea"/>';
 Result+=Text(CX+R,CY-3,Tick(RadialMax*I/5),'font-size="9"'); end;
 for I:=0 to 11 do begin Ratio:=I*Pi/6; X:=CX+RadialMax/DY*PH*Cos(Ratio); Y:=CY-RadialMax/DY*PH*Sin(Ratio);
 if Grid then Result+='<path d="M'+Num(CX)+' '+Num(CY)+'L'+Num(X)+' '+Num(Y)+'" stroke="#dce3ea"/>';
 Result+=Text(X+12*Cos(Ratio),Y-12*Sin(Ratio),IntToStr(I*30)+'°','text-anchor="middle" font-size="9"'); end;
 end;
 Result+='<rect x="100" y="60" width="550" height="'+Num(PH)+'" fill="none" stroke="#536271"/><g clip-path="url(#plot-clip)">';
 for I:=0 to High(Curves) do begin
 Points:=''; for J:=0 to High(Curves[I].X.Items) do begin if J mod 256=0 then CheckCancelled; Points+=SX(Curves[I].X.Items[J].V/XScale)+','+SY(Curves[I].Y.Items[J].V/YScale)+' ' end;
 Dash:=''; case Curves[I].Style of '--':Dash:='8 5'; ':':Dash:='2 4'; '-.':Dash:='8 4 2 4' end;
 if Curves[I].Style<>'none' then begin
 if Curves[I].Filled then Points+=SX(Curves[I].X.Items[0].V/XScale)+','+SY(Curves[I].Y.Items[0].V/YScale);
 Result+='<polyline fill="none" stroke="'+Curves[I].Color+'" stroke-width="'+Num(Curves[I].Width)+'" stroke-dasharray="'+Dash+'" points="'+Points+'"/>';
 end;
 if Curves[I].Marker<>'none' then for J:=0 to High(Curves[I].X.Items) do begin
 if J mod 256=0 then CheckCancelled; X:=100+(TX(Curves[I].X.Items[J].V/XScale)-XMin)/DX*550; Y:=Bottom-(TY(Curves[I].Y.Items[J].V/YScale)-YMin)/DY*PH; if ReverseY then Y:=60+(TY(Curves[I].Y.Items[J].V/YScale)-YMin)/DY*PH;
 Result+=MarkerShape(Curves[I],X,Y);
 end;
 end; Result+='</g>';
 if LegendVisible then begin
 L:=0; for I:=0 to High(Curves) do if Curves[I].DisplayName<>'' then Inc(L);
 LegendX:=460; LegendY:=72; if Pos('west',LegendPosition)>0 then LegendX:=110; if Pos('south',LegendPosition)>0 then LegendY:=Bottom-20*L-10;
 Result+='<rect x="'+Num(LegendX-4)+'" y="'+Num(LegendY-10)+'" width="180" height="'+IntToStr(20*L+8)+'" fill="white" fill-opacity="0.9" stroke="#bcc6d0"/>';
 for I:=0 to High(Curves) do if Curves[I].DisplayName<>'' then begin Result+='<path d="M'+Num(LegendX)+' '+Num(LegendY)+'h20" stroke="'+Curves[I].Color+'" stroke-width="2"/>'; Result+=Text(LegendX+25,LegendY+4,Curves[I].DisplayName,''); LegendY+=20 end;
 end;
 if ColorBar then begin
 for I:=0 to 19 do begin Ratio:=I/19; Face:='#'+IntToHex(Round(40+210*Ratio),2)+IntToHex(Round(80+120*(1-Abs(2*Ratio-1))),2)+IntToHex(Round(220-180*Ratio),2);
 Result+='<rect x="660" y="'+Num(Bottom-(I+1)*PH/20)+'" width="10" height="'+Num(PH/20+0.1)+'" fill="'+Face+'"/>' end;
 Result+=Text(670,50,Tick(ColorMax),'font-size="8" text-anchor="end"'); Result+=Text(670,Bottom+15,Tick(ColorMin),'font-size="8" text-anchor="end"')+Text(670,Bottom+27,ColorUnit,'font-size="8" text-anchor="end"');
 end;
 XL:=XLabel; if XL='' then begin XL:='x'; if XUnitName<>'' then XL+=' ['+XUnitName+']' else if DimText(XUnit)<>'' then XL+=' ['+Num(XScale)+' '+DimText(XUnit)+']' end;
 YL:=YLabel; if YL='' then begin YL:='y'; if YUnitName<>'' then YL+=' ['+YUnitName+']' else if DimText(YUnit)<>'' then YL+=' ['+Num(YScale)+' '+DimText(YUnit)+']' end;
 Result+=Text(365,Bottom+60,XL,'text-anchor="middle"'); Result+=Text(0,0,YL,'text-anchor="middle" transform="translate(18 '+Num(60+PH/2)+') rotate(-90)"');
 Result+='</g></svg>';
end;
end.
