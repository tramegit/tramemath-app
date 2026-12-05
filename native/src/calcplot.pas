unit CalcPlot;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Math, CalcCore;
const PlotOutputPrefix=#1+'svg:';
 PlotColorNames:array[0..6] of string=('blue','red','green','black','magenta','cyan','yellow');
 PlotStyleNames:array[0..4] of string=('-','--',':','-.','none');
type
 TPlotCurve=record X,Y:TQuantity; Color,Style,Marker,FillColor:string; Width,FaceAlpha:Double; Filled:Boolean end;
 TCalcPlot=class
 private
  Curves:array of TPlotCurve;
  XUnit,YUnit:TQuantity; XScale,YScale:Double;
  Caption,XLabel,YLabel:string; Grid,Hold:Boolean;
  procedure Add(X,Y:TQuantity; const Color,Style,Marker:string; Width:Double);
 public
  NewFigure:Boolean;
  function Command(const S:string; Engine:TCalcEngine):Boolean;
  function SVG:string;
  function HasCurves:Boolean;
 end;
function SplitArguments(const S:string):TStringList;
function StringArgument(const S:string):string;
implementation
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
begin
 case LowerCase(S) of
 'r','red':Result:='#d62728'; 'g','green':Result:='#228833'; 'b','blue':Result:='#1765b3';
 'k','black':Result:='#111111'; 'm','magenta':Result:='#aa33aa'; 'c','cyan':Result:='#009999'; 'y','yellow':Result:='#c09000';
 else raise Exception.Create('Supported plot colors: red, green, blue, black, magenta, cyan, yellow') end;
end;
function TCalcPlot.HasCurves:Boolean;
begin Result:=Length(Curves)>0 end;
procedure TCalcPlot.Add(X,Y:TQuantity; const Color,Style,Marker:string; Width:Double);
var I,N:Integer;
begin
 RequireReal(X); RequireReal(Y);
 if not X.IsVector or not Y.IsVector or (X.Rows>1) and (X.Cols>1) or (Y.Rows>1) and (Y.Cols>1) then raise Exception.Create('Plot data must be vectors');
 N:=Length(X.Items); if (N<>Length(Y.Items)) or (N<1) then raise Exception.Create('Plot vectors must have the same non-zero length');
 if not HasCurves then begin XUnit:=X; YUnit:=Y end else if not Compatible(X,XUnit) or not Compatible(Y,YUnit) then raise Exception.Create('Plot series require compatible axis dimensions');
 if (Width<=0) or (Width>20) then raise Exception.Create('Line width must be between 0 and 20');
 I:=Length(Curves); if I>=100 then raise Exception.Create('Plot limit is 100 series'); SetLength(Curves,I+1);
 Curves[I].X:=X; Curves[I].Y:=Y; Curves[I].Color:=ColorName(Color); Curves[I].Style:=Style; Curves[I].Marker:=Marker; Curves[I].Width:=Width;
end;
function TCalcPlot.Command(const S:string; Engine:TCalcEngine):Boolean;
var Name,Body,Color,Style,Marker,FaceColor,Key,T:string; A:TStringList; P,I,N:Integer; X,Y,Q:TQuantity; Width,FaceAlpha:Double;
begin
 NewFigure:=False; P:=Pos('(',S); if P>0 then begin Name:=Trim(Copy(S,1,P-1)); Body:=Copy(S,P+1,Length(S)-P-1) end else begin P:=Pos(' ',S); if P=0 then begin Name:=S; Body:='' end else begin Name:=Copy(S,1,P-1); Body:=Trim(Copy(S,P+1,MaxInt)) end end;
 Result:=(Name='figure') or (Name='plot') or (Name='fill') or (Name='line') or (Name='grid') or (Name='title') or (Name='xlabel') or (Name='ylabel') or (Name='hold'); if not Result then Exit;
 if Name='figure' then begin
 if Body<>'' then raise Exception.Create('Use figure or figure() to start a new plot.');
 Curves:=nil; Caption:=''; XLabel:=''; YLabel:=''; Grid:=False; Hold:=False; NewFigure:=True; Exit;
 end;
 if (Pos('(',S)>0) and (S[Length(S)]<>')') then raise Exception.Create('Missing command parenthesis');
 if (Name='grid') or (Name='hold') then begin if (Body<>'on') and (Body<>'off') then raise Exception.Create(Name+' requires on or off'); if Name='grid' then Grid:=Body='on' else Hold:=Body='on'; Exit end;
 A:=SplitArguments(Body);
 try
 if (Name='title') or (Name='xlabel') or (Name='ylabel') then begin
 if A.Count<>1 then raise Exception.Create(Name+' requires one text argument'); T:=StringArgument(A[0]);
 if Name='title' then Caption:=T else if Name='xlabel' then XLabel:=T else YLabel:=T; Exit;
 end;
 Color:='blue'; Style:='-'; Marker:='none'; Width:=1.5; FaceColor:='blue'; FaceAlpha:=1;
 if (Name='plot') or (Name='fill') then begin
 if A.Count<1 then raise Exception.Create('Use plot(y) or plot(x, y)');
 if (Name='fill') and (A.Count<3) then raise Exception.Create('Use fill(x, y, "blue", "facealpha", 0.25).');
 if (Name='plot') and ((A.Count=1) or ((A.Count>1) and (A[1]<>'') and (A[1][1] in ['"',chr(39)]))) then begin Y:=Engine.Eval(A[0]); if not Y.IsVector then raise Exception.Create('Plot data must be a vector'); N:=Length(Y.Items); X:=Y; X.Items:=Copy(Y.Items); X.D:=Scalar(0).D; for I:=0 to N-1 do X.Items[I]:=Scalar(I+1); P:=1 end
 else begin X:=Engine.Eval(A[0]); Y:=Engine.Eval(A[1]); P:=2 end;
 if not Hold then begin NewFigure:=True; Curves:=nil; Caption:=''; XLabel:=''; YLabel:='' end;
 if not HasCurves then begin XScale:=Engine.PreferredScale(A[0]); if P=1 then begin XScale:=1; YScale:=Engine.PreferredScale(A[0]) end else YScale:=Engine.PreferredScale(A[1]) end;
 if Name='fill' then begin FaceColor:=StringArgument(A[P]); ColorName(FaceColor); Color:=FaceColor; Inc(P); Style:='none' end
 else if (P<A.Count) and ((A.Count-P) mod 2=1) then begin
 T:=StringArgument(A[P]); Inc(P); if T='' then raise Exception.Create('Empty line style');
 if T[1] in ['r','g','b','k','m','c','y'] then begin Color:=T[1]; Delete(T,1,1) end;
 I:=Pos('o',T); if I>0 then begin Marker:='o'; Delete(T,I,1); if T='' then Style:='none' end;
 if T<>'' then begin if (T<>'-') and (T<>'--') and (T<>':') and (T<>'-.') then raise Exception.Create('Supported line styles: -, --, :, -.'); Style:=T end;
 end;
 end else begin X:=Scalar(0); Y:=Scalar(0); P:=0 end;
 if (A.Count-P) mod 2<>0 then raise Exception.Create('Plot options require name/value pairs');
 while P<A.Count do begin
 Key:=LowerCase(StringArgument(A[P])); T:=A[P+1]; Inc(P,2);
 case Key of
 'xdata':X:=Engine.Eval(T); 'ydata':Y:=Engine.Eval(T);
 'color':Color:=StringArgument(T); 'linewidth':begin Q:=Engine.Eval(T); RequireScalar(Q); if not Compatible(Q,Scalar(0)) then raise Exception.Create('Line width must be dimensionless'); Width:=Q.V end;
 'linestyle':begin Style:=StringArgument(T); if (Style<>'none') and (Style<>'-') and (Style<>'--') and (Style<>':') and (Style<>'-.') then raise Exception.Create('Unsupported line style') end;
 'marker':begin Marker:=StringArgument(T); if (Marker<>'none') and (Marker<>'o') then raise Exception.Create('Supported markers: o, none') end;
 'facealpha':begin
 if Name<>'fill' then raise Exception.Create('facealpha is an option for fill.');
 Q:=Engine.Eval(T); RequireScalar(Q);
 if not Compatible(Q,Scalar(0)) or (Q.V<0) or (Q.V>1) then raise Exception.Create('Face alpha must be a dimensionless value from 0 to 1.');
 FaceAlpha:=Q.V;
 end;
 'edgecolor':begin
 if Name<>'fill' then raise Exception.Create('edgecolor is an option for fill.');
 T:=StringArgument(T); if LowerCase(T)='none' then Style:='none' else begin ColorName(T); Color:=T; Style:='-' end;
 end;
 else raise Exception.Create('Unsupported plot option: '+Key) end;
 end;
 if (Name='line') and not HasCurves then begin NewFigure:=True; XScale:=1; YScale:=1 end;
 if (Name='fill') and (not X.IsVector or (Length(X.Items)<3)) then raise Exception.Create('fill requires at least three polygon vertices.');
 Add(X,Y,Color,Style,Marker,Width);
 if Name='fill' then begin I:=High(Curves); Curves[I].Filled:=True; Curves[I].FillColor:=ColorName(FaceColor); Curves[I].FaceAlpha:=FaceAlpha end;
 finally A.Free end;
end;
function TCalcPlot.SVG:string;
var XMin,XMax,YMin,YMax,DX,DY,X,Y:Double; I,J:Integer; Points,Dash,XL,YL:string;
 function Tick(V:Double):string;
 var F:TFormatSettings;
 begin F:=DefaultFormatSettings; F.DecimalSeparator:='.'; Result:=FloatToStrF(V,ffGeneral,4,0,F) end;
 function SX(V:Double):string; begin Result:=Num(100+(V-XMin)/DX*550) end;
 function SY(V:Double):string; begin Result:=Num(350-(V-YMin)/DY*290) end;
 function Text(X,Y:Double; const Value,Extra:string):string;
 begin Result:='<text x="'+Num(X)+'" y="'+Num(Y)+'" '+Extra+'>'+Xml(Value)+'</text>' end;
begin
 if not HasCurves then Exit('');
 XMin:=Infinity; XMax:=-Infinity; YMin:=Infinity; YMax:=-Infinity;
 for I:=0 to High(Curves) do for J:=0 to High(Curves[I].X.Items) do begin X:=Curves[I].X.Items[J].V/XScale; Y:=Curves[I].Y.Items[J].V/YScale; XMin:=Min(XMin,X); XMax:=Max(XMax,X); YMin:=Min(YMin,Y); YMax:=Max(YMax,Y) end;
 if XMin=XMax then begin XMin-=0.5; XMax+=0.5 end; if YMin=YMax then begin YMin-=0.5; YMax+=0.5 end;
 DY:=(YMax-YMin)*0.05; YMin-=DY; YMax+=DY; DX:=XMax-XMin; DY:=YMax-YMin;
 if IsNan(DX) or IsInfinite(DX) or IsNan(DY) or IsInfinite(DY) or (DX<=0) or (DY<=0) then raise Exception.Create('Plot range exceeds floating-point limits');
 Result:='<svg xmlns="http://www.w3.org/2000/svg" width="700" height="430" viewBox="0 0 700 430"><rect width="700" height="430" fill="white"/><g font-family="DejaVu Sans" font-size="12" fill="#253342">';
 Result+=Text(365,28,Caption,'text-anchor="middle" font-size="17"');
 // Fill behind the grid and line series so the curve and axes remain legible.
 for I:=0 to High(Curves) do if Curves[I].Filled then begin
 Points:=''; for J:=0 to High(Curves[I].X.Items) do Points+=SX(Curves[I].X.Items[J].V/XScale)+','+SY(Curves[I].Y.Items[J].V/YScale)+' ';
 Result+='<polygon fill="'+Curves[I].FillColor+'" fill-opacity="'+Num(Curves[I].FaceAlpha)+'" stroke="none" points="'+Points+'"/>';
 end;
 for I:=0 to 5 do begin
 X:=100+I*110; Y:=350-I*58;
 if Grid then Result+='<path d="M'+Num(X)+' 60V350 M100 '+Num(Y)+'H650" stroke="#dce3ea" fill="none"/>';
 Result+=Text(X,371,Tick(XMin+DX*I/5),'text-anchor="middle"'); Result+=Text(90,Y+4,Tick(YMin+DY*I/5),'text-anchor="end"');
 end;
 Result+='<rect x="100" y="60" width="550" height="290" fill="none" stroke="#536271"/>';
 for I:=0 to High(Curves) do begin
 Points:=''; for J:=0 to High(Curves[I].X.Items) do Points+=SX(Curves[I].X.Items[J].V/XScale)+','+SY(Curves[I].Y.Items[J].V/YScale)+' ';
 Dash:=''; case Curves[I].Style of '--':Dash:='8 5'; ':':Dash:='2 4'; '-.':Dash:='8 4 2 4' end;
 if Curves[I].Style<>'none' then begin
 if Curves[I].Filled then Points+=SX(Curves[I].X.Items[0].V/XScale)+','+SY(Curves[I].Y.Items[0].V/YScale);
 Result+='<polyline fill="none" stroke="'+Curves[I].Color+'" stroke-width="'+Num(Curves[I].Width)+'" stroke-dasharray="'+Dash+'" points="'+Points+'"/>';
 end;
 if Curves[I].Marker='o' then for J:=0 to High(Curves[I].X.Items) do Result+='<circle cx="'+SX(Curves[I].X.Items[J].V/XScale)+'" cy="'+SY(Curves[I].Y.Items[J].V/YScale)+'" r="3" fill="white" stroke="'+Curves[I].Color+'" stroke-width="'+Num(Curves[I].Width)+'"/>';
 end;
 XL:=XLabel; if XL='' then begin XL:='x'; if DimText(XUnit)<>'' then XL+=' ['+Num(XScale)+' '+DimText(XUnit)+']' end;
 YL:=YLabel; if YL='' then begin YL:='y'; if DimText(YUnit)<>'' then YL+=' ['+Num(YScale)+' '+DimText(YUnit)+']' end;
 Result+=Text(365,410,XL,'text-anchor="middle"'); Result+=Text(0,0,YL,'text-anchor="middle" transform="translate(18 205) rotate(-90)"');
 Result+='</g></svg>';
end;
end.
