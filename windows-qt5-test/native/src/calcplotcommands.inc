function IsPlotDataCommand(const Name:string):Boolean;
begin Result:=AnsiMatchStr(LowerCase(Name),['plot','line','fill','scatter','stem','stairs','bar','barh','area','hist','errorbar','semilogx','semilogy','loglog','fplot','tmparametric','polar','imagesc','contour']) end;
function IsPlotCommand(const Name:string):Boolean;
begin Result:=IsPlotDataCommand(Name) or AnsiMatchStr(LowerCase(Name),['figure','hold','grid','title','xlabel','ylabel','legend','xlim','ylim','xunit','yunit','axis','plotsize','colorbar','xscale','yscale']) end;
procedure TCalcPlot.CheckCancelled;
begin if (Cancel<>nil) and Cancel.CheckTerminated then raise EAbort.Create('Plot evaluation cancelled') end;
constructor TCalcPlot.Create;
begin inherited; Reset end;
procedure TCalcPlot.Reset;
begin Curves:=nil; Caption:=''; XLabel:=''; YLabel:=''; XUnitName:=''; YUnitName:=''; XScale:=1; YScale:=1; Grid:=False; Hold:=False; LogX:=False; LogY:=False; PolarAxes:=False; ReverseY:=False; EqualAxes:=False; ManualX:=False; ManualY:=False; LegendVisible:=False; LegendPosition:='northeast'; ColorBar:=False; ImageWidth:=700; ImageHeight:=430 end;
function TCalcPlot.AdvancedCommand(const Name,Body:string; Engine:TCalcEngine):Boolean;
var A:TStringList; Data:TQuantities; Q,X,Y,Z,XData,E1,E2,Interval,F1,F2,Previous:TQuantity;
    I,J,K,P,N,NC,NR,Bins,First,GroupStart,SampleCount,Depth:Integer;
    Color,Style,Marker,Face,MarkerFace,LabelText,Mode,Key,T,FnName,Fn2Name:string;
    Width,Alpha,MarkerSize,Base,Top,BW,Step,LowerBound,UpperBound,V,C0,C1,Level,Theta:Double;
    SamplesX,SamplesY:TQuantity; Valid:array of Boolean; HadFn,HadFn2,Horizontal,Stacked,OriginalHold,OriginalNew:Boolean;
 procedure Numeric(const Value:TQuantity; const What:string);
 begin RequireScalar(Value); RequireReal(Value); if not Compatible(Value,Scalar(0)) then raise Exception.Create(What+' must be dimensionless') end;
 function Number(const Expression,What:string):Double;
 var V:TQuantity;
 begin V:=Engine.Eval(Expression); Numeric(V,What); Result:=V.V end;
 function Vector(const Values:array of Double; const Units:TQuantity):TQuantity;
 var B:Integer;
 begin Result:=ArrayValue(1,Length(Values)); Result.D:=Units.D; for B:=0 to High(Values) do begin Result.Items[B]:=Scalar(Values[B]); Result.Items[B].D:=Units.D end end;
 procedure Curve(const XX,YY:TQuantity; Filled:Boolean=False; const FillColor:string='');
 var H:Integer;
 begin
 Add(XX,YY,Color,Style,Marker,Width); H:=High(Curves); Curves[H].Filled:=Filled; if Filled then Curves[H].FillColor:=ColorName(FillColor); Curves[H].FaceAlpha:=Alpha; Curves[H].MarkerSize:=MarkerSize; Curves[H].MarkerFace:=MarkerFace;
 if H=GroupStart then begin Curves[H].DisplayName:=LabelText; if LabelText='' then Curves[H].DisplayName:='Series '+IntToStr(H+1) end;
 end;
 function Column(const Value:TQuantity; Index,Count:Integer):TQuantity;
 var R:Integer;
 begin
 if not Value.IsVector then begin Result:=ArrayValue(1,Count); Result.D:=Value.D; for R:=0 to Count-1 do Result.Items[R]:=Value; Exit end;
 if (Value.Rows=1) or (Value.Cols=1) then Exit(Value);
 Result:=ArrayValue(1,Count); Result.D:=Value.D;
 if Value.Rows=Count then for R:=0 to Count-1 do Result.Items[R]:=Value.Items[R*Value.Cols+Index]
 else if Value.Cols=Count then for R:=0 to Count-1 do Result.Items[R]:=Value.Items[Index*Value.Cols+R]
 else raise Exception.Create('Matrix rows or columns must match the coordinate vector');
 end;
 function LengthOf(const Value:TQuantity):Integer;
 begin if Value.IsVector then Result:=Length(Value.Items) else Result:=1 end;
 function At(const Value:TQuantity; Index:Integer):Double;
 begin if Value.IsVector then Result:=Value.Items[Index].V else Result:=Value.V end;
 procedure Segment(X0,Y0,X1,Y1:Double);
 begin Curve(Vector([X0,X1],X),Vector([Y0,Y1],Y)) end;
 procedure Polygon(const XX,YY:array of Double);
 begin Curve(Vector(XX,X),Vector(YY,Y),True,Face) end;
 procedure StyleFormat(Value:string);
 var H:Integer;
 begin
 if Value='' then raise Exception.Create('Empty plot format');
 for H:=Length(Value) downto 1 do if Value[H] in ['r','g','b','k','m','c','y','w'] then begin Color:=Value[H]; Delete(Value,H,1) end;
 for H:=Length(Value) downto 1 do if (Value<>'-.') and (Value[H] in ['o','s','d','^','v','<','>','x','+','*','.']) then begin Marker:=Value[H]; Delete(Value,H,1) end;
 if Value='' then Style:='none' else Style:=Value;
 end;
 function FreshFunction(const Value:TQuantity; const Stem:string):string;
 begin Result:=Stem; while Engine.HasVariable(Result) do Result+='_'; Engine.Define(Result,Value) end;
 function EvaluateSample(TValue:Double; out XX,YY:Double):Boolean;
 var Arg,V1,V2:TQuantity;
 begin
 CheckCancelled; Result:=False;
 try
 Arg:=Scalar(TValue); Arg.D:=Interval.D;
 T:=QuantityText(Arg); if DimText(Arg)<>'' then T:='('+T+')*('+DimText(Arg)+')';
 V1:=Engine.Eval(FnName+'('+T+')'); RequireScalar(V1); RequireReal(V1);
 if Name='tmparametric' then begin V2:=Engine.Eval(Fn2Name+'('+T+')'); RequireScalar(V2); RequireReal(V2); XX:=V1.V; YY:=V2.V; X.D:=V1.D; Y.D:=V2.D end
 else if Name='polar' then begin Numeric(Arg,'Polar angle'); XX:=V1.V*Cos(TValue); YY:=V1.V*Sin(TValue); X.D:=V1.D; Y.D:=V1.D end
 else begin XX:=TValue; YY:=V1.V; X.D:=Interval.D; Y.D:=V1.D end;
 Result:=not (IsNan(XX) or IsInfinite(XX) or IsNan(YY) or IsInfinite(YY));
 except on Ex:EAbort do raise; on Ex:Exception do Result:=False end;
 end;
 procedure SampleFunctions;
 var R,Start,H:Integer; TX,TY,MX,MY,TT,Err:Double; Good:Boolean;
 procedure Flush;
 var B:Integer; XX,YY:TQuantity;
 begin
 if Length(SamplesX.Items)=0 then Exit;
 XX:=SamplesX; YY:=SamplesY; XX.D:=X.D; YY.D:=Y.D;
 for B:=0 to High(XX.Items) do XX.Items[B].D:=XX.D;
 for B:=0 to High(YY.Items) do YY.Items[B].D:=YY.D;
 Curve(XX,YY); SamplesX:=ArrayValue(1,0); SamplesY:=ArrayValue(1,0);
 end;
 procedure Append(A,B:Double);
 var H:Integer;
 begin
 H:=Length(SamplesX.Items); if H>20000 then raise Exception.Create('Function plot sampling limit exceeded');
 SetLength(SamplesX.Items,H+1); SetLength(SamplesY.Items,H+1); SamplesX.Items[H]:=Scalar(A); SamplesY.Items[H]:=Scalar(B); SamplesX.Cols:=H+1; SamplesY.Cols:=H+1;
 end;
 procedure Refine(T0,T1,X0,Y0,X1,Y1:Double; D:Integer);
 var M,A,B,Delta:Double;
 begin
 M:=(T0+T1)/2;
 if not EvaluateSample(M,A,B) then begin Flush; Append(X1,Y1); Exit end;
 Delta:=Abs(B-(Y0+Y1)/2)+Abs(A-(X0+X1)/2);
 if Delta>0.02*(1+Abs(Y0)+Abs(Y1)+Abs(X0)+Abs(X1)) then begin
 if D<8 then begin Refine(T0,M,X0,Y0,A,B,D+1); Refine(M,T1,A,B,X1,Y1,D+1) end
 else begin Flush; Append(X1,Y1) end;
 end else Append(X1,Y1);
 end;
 begin
 SamplesX:=ArrayValue(1,0); SamplesY:=ArrayValue(1,0); Good:=False; MX:=0; MY:=0; LowerBound:=0;
 for R:=0 to SampleCount-1 do begin
 TT:=Interval.Items[0].V+(Interval.Items[1].V-Interval.Items[0].V)*R/(SampleCount-1);
 if EvaluateSample(TT,TX,TY) then begin
 if Good then Refine(LowerBound,TT,MX,MY,TX,TY,0) else Append(TX,TY);
 MX:=TX; MY:=TY; LowerBound:=TT; Good:=True;
 end else begin Flush; Good:=False end;
 end;
 Flush; if Length(Curves)=First then raise Exception.Create('No valid function samples. Check the function, units and interval.');
 end;
 function HeatColor(U:Double):string;
 begin U:=EnsureRange(U,0,1); Result:='#'+IntToHex(Round(40+210*U),2)+IntToHex(Round(80+120*(1-Abs(2*U-1))),2)+IntToHex(Round(220-180*U),2) end;
 procedure MatrixField;
 var R,C,H,V0:Integer; XX,YY:array[0..3] of Double; ZZ:array[0..3] of Double;
     CrossX,CrossY:array[0..3] of Double; NCross:Integer; A0,A1,W:Double;
 begin
 if not Z.IsVector or (Z.Rows<2) or (Z.Cols<2) then raise Exception.Create(Name+' requires a matrix with at least 2 rows and 2 columns');
 if Z.Rows*Z.Cols>40000 then raise Exception.Create('Matrix plot limit is 40000 cells');
 if LengthOf(X)<>Z.Cols then raise Exception.Create('X coordinates must match matrix columns');
 if LengthOf(Y)<>Z.Rows then raise Exception.Create('Y coordinates must match matrix rows');
 RequireReal(Z); ColorMin:=Z.Items[0].V; ColorMax:=ColorMin; for H:=0 to High(Z.Items) do begin ColorMin:=Min(ColorMin,Z.Items[H].V); ColorMax:=Max(ColorMax,Z.Items[H].V) end;
 ColorUnit:=DimText(Z); ColorBar:=True; Style:='none';
 if Name='imagesc' then begin
 for R:=0 to Z.Rows-1 do for C:=0 to Z.Cols-1 do begin
 if C=0 then A0:=At(X,0)-(At(X,1)-At(X,0))/2 else A0:=(At(X,C-1)+At(X,C))/2;
 if C=Z.Cols-1 then A1:=At(X,C)+(At(X,C)-At(X,C-1))/2 else A1:=(At(X,C)+At(X,C+1))/2;
 if R=0 then Base:=At(Y,0)-(At(Y,1)-At(Y,0))/2 else Base:=(At(Y,R-1)+At(Y,R))/2;
 if R=Z.Rows-1 then Top:=At(Y,R)+(At(Y,R)-At(Y,R-1))/2 else Top:=(At(Y,R)+At(Y,R+1))/2;
 W:=0.5; if ColorMax>ColorMin then W:=(Z.Items[R*Z.Cols+C].V-ColorMin)/(ColorMax-ColorMin);
 Face:=HeatColor(W); Polygon([A0,A1,A1,A0],[Base,Base,Top,Top]);
 end; Exit end;
 Style:='-';
 for V0:=1 to Bins do begin
 Level:=ColorMin+(ColorMax-ColorMin)*V0/(Bins+1); Color:=HeatColor(V0/(Bins+1));
 for R:=0 to Z.Rows-2 do for C:=0 to Z.Cols-2 do begin
 if C mod 64=0 then CheckCancelled; XX[0]:=At(X,C); XX[1]:=At(X,C+1); XX[2]:=XX[1]; XX[3]:=XX[0];
 YY[0]:=At(Y,R); YY[1]:=YY[0]; YY[2]:=At(Y,R+1); YY[3]:=YY[2];
 ZZ[0]:=Z.Items[R*Z.Cols+C].V; ZZ[1]:=Z.Items[R*Z.Cols+C+1].V; ZZ[2]:=Z.Items[(R+1)*Z.Cols+C+1].V; ZZ[3]:=Z.Items[(R+1)*Z.Cols+C].V; NCross:=0;
 for H:=0 to 3 do begin K:=(H+1) mod 4;
 if (ZZ[H]>Level)<>(ZZ[K]>Level) then begin W:=(Level-ZZ[H])/(ZZ[K]-ZZ[H]); CrossX[NCross]:=XX[H]+W*(XX[K]-XX[H]); CrossY[NCross]:=YY[H]+W*(YY[K]-YY[H]); Inc(NCross) end;
 end;
 H:=0; while H+1<NCross do begin Segment(CrossX[H],CrossY[H],CrossX[H+1],CrossY[H+1]); Inc(H,2) end;
 end;
 end;
 if Length(Curves)=First then raise Exception.Create('No contours in the selected matrix');
 end;
begin
 Result:=IsPlotCommand(Name); if not Result then Exit;
 if Name='figure' then begin if Body<>'' then raise Exception.Create('Use figure or figure()'); Reset; NewFigure:=True; Exit end;
 if (Name='grid') or (Name='hold') or (Name='colorbar') then begin
 T:=LowerCase(Body); if T='' then T:='on'; if not AnsiMatchStr(T,['on','off']) then raise Exception.Create(Name+' requires on or off');
 if Name='grid' then Grid:=T='on' else if Name='hold' then Hold:=T='on' else ColorBar:=T='on'; Exit end;
 A:=SplitArguments(Body);
 try
 if AnsiMatchStr(Name,['title','xlabel','ylabel','xunit','yunit','axis','xscale','yscale']) then begin
 if A.Count<>1 then raise Exception.Create(Name+' requires one quoted string'); T:=StringArgument(A[0]);
 case Name of
 'title':Caption:=T; 'xlabel':XLabel:=T; 'ylabel':YLabel:=T;
 'xscale','yscale':begin if not AnsiMatchStr(T,['linear','log']) then raise Exception.Create('Axis scale must be linear or log'); if Name='xscale' then LogX:=T='log' else LogY:=T='log' end;
 'axis':begin if not AnsiMatchStr(T,['equal','normal']) then raise Exception.Create('Use axis("equal") or axis("normal")'); EqualAxes:=T='equal' end;
 'xunit','yunit':begin
 Q:=Engine.Eval(T); RequireScalar(Q); RequireReal(Q); if Q.V<=0 then raise Exception.Create('Axis unit must be positive');
 if Name='xunit' then begin if HasCurves and not Compatible(Q,XUnit) then raise Exception.Create('Incompatible X-axis unit'); XScale:=Q.V; XUnitName:=T; if PolarAxes then begin YScale:=Q.V; YUnitName:=T end end
 else begin if HasCurves and not Compatible(Q,YUnit) then raise Exception.Create('Incompatible Y-axis unit'); YScale:=Q.V; YUnitName:=T; if PolarAxes then begin XScale:=Q.V; XUnitName:=T end end;
 end;
 end; Exit end;
 if (Name='xlim') or (Name='ylim') then begin
 if A.Count<>1 then raise Exception.Create(Name+' requires [minimum maximum]'); Q:=Engine.Eval(A[0]); RequireReal(Q);
 if not Q.IsVector or (Length(Q.Items)<>2) or (Q.Items[0].V>=Q.Items[1].V) then raise Exception.Create('Axis limits must be an increasing pair');
 if Name='xlim' then begin LimitX:=Q; ManualX:=True end else begin LimitY:=Q; ManualY:=True end; Exit end;
 if Name='plotsize' then begin if A.Count<>2 then raise Exception.Create('Use plotsize(width_mm,height_mm)'); ImageWidth:=Number(A[0],'Plot width')*700/180; ImageHeight:=Number(A[1],'Plot height')*700/180;
 if (ImageWidth<150) or (ImageWidth>4000) or (ImageHeight<120) or (ImageHeight>4000) then raise Exception.Create('Plot dimensions must be between 40 and 1000 mm'); Exit end;
 if Name='legend' then begin
 LegendVisible:=True; P:=0; J:=0;
 if (A.Count=1) and (StringArgument(A[0])='off') then begin LegendVisible:=False; Exit end;
 while P<A.Count do begin T:=StringArgument(A[P]); Inc(P); if LowerCase(T)='location' then begin if P>=A.Count then raise Exception.Create('Missing legend location'); LegendPosition:=StringArgument(A[P]); Inc(P); Continue end;
 while (J<Length(Curves)) and (Curves[J].DisplayName='') do Inc(J);
 if J>=Length(Curves) then begin if P-1<Length(Curves) then J:=P-1 else Break end;
 Curves[J].DisplayName:=T; Inc(J);
 end; Exit end;
 if not Hold and (Name<>'line') then begin
 Curves:=nil; Caption:=''; XLabel:=''; YLabel:=''; ManualX:=False; ManualY:=False; XUnitName:=''; YUnitName:=''; LogX:=False; LogY:=False; PolarAxes:=False; ReverseY:=False; LegendVisible:=False; ColorBar:=False; NewFigure:=True;
 end;
 if not HasCurves then begin XScale:=1; YScale:=1 end;
 First:=Length(Curves); GroupStart:=First;
 Color:='blue'; Style:='-'; Marker:='none'; Face:='blue'; MarkerFace:='white'; Width:=1.5; Alpha:=1; MarkerSize:=6; LabelText:=''; Mode:='grouped'; Bins:=10; SampleCount:=201;
 if Name='scatter' then begin Marker:='o'; Style:='none' end;
 if AnsiMatchStr(Name,['bar','barh','hist','area','imagesc']) then Style:='none';
 P:=0; SetLength(Data,0); E1:=Scalar(0); E2:=Scalar(0);
 if Name='line' then begin X:=Scalar(0); Y:=Scalar(0) end
 else begin
 while (P<A.Count) and (A[P]<>'') and not (A[P][1] in ['"',chr(39)]) do begin
 SetLength(Data,Length(Data)+1); Data[High(Data)]:=Engine.Eval(A[P]); Inc(P); if Length(Data)>4 then raise Exception.Create('Too many plot data arguments');
 end;
 if Length(Data)=0 then raise Exception.Create('Enter plot data or a function');
 if (P<A.Count) and ((A.Count-P) mod 2=1) then begin
 T:=StringArgument(A[P]); Inc(P);
 if AnsiMatchStr(T,['grouped','stacked']) then Mode:=T
 else if (Name='scatter') and (Length(T)>1) and (T<>'--') and (T<>'-.') then Color:=T
 else if (Name='fill') then begin Face:=T; Color:=T; Style:='none' end else StyleFormat(T);
 end;
 end;
 if (A.Count-P) mod 2<>0 then raise Exception.Create('Plot properties require name/value pairs');
 while P<A.Count do begin
 Key:=LowerCase(StringArgument(A[P])); T:=A[P+1]; Inc(P,2);
 case Key of
 'color':Color:=StringArgument(T); 'linestyle':Style:=StringArgument(T); 'linewidth':Width:=Number(T,'Line width');
 'marker':Marker:=StringArgument(T); 'markersize':MarkerSize:=Number(T,'Marker size'); 'markerfacecolor':MarkerFace:=StringArgument(T);
 'facecolor':Face:=StringArgument(T); 'facealpha':Alpha:=Number(T,'Opacity'); 'displayname':LabelText:=StringArgument(T);
 'edgecolor':begin T:=StringArgument(T); if T='none' then Style:='none' else begin Color:=T; Style:='-' end end;
 'xdata':X:=Engine.Eval(T); 'ydata':Y:=Engine.Eval(T);
 'samples':SampleCount:=Round(Number(T,'Sample count')); 'bins','levels':Bins:=Round(Number(T,'Count'));
 'layout':Mode:=StringArgument(T);
 else raise Exception.Create('Unsupported plot option: '+Key) end;
 end;
 ColorName(Color); ColorName(Face); if MarkerFace<>'none' then ColorName(MarkerFace);
 if not AnsiMatchStr(Style,['-','--',':','-.','none']) then raise Exception.Create('Unsupported line style');
 if not AnsiMatchStr(Marker,['none','o','s','d','^','v','<','>','x','+','*','.']) then raise Exception.Create('Unsupported marker');
 if (Alpha<0) or (Alpha>1) then raise Exception.Create('Opacity must be between 0 and 1');
 if (MarkerSize<=0) or (MarkerSize>40) then raise Exception.Create('Marker size must be greater than 0 and at most 40');
 if (SampleCount<3) or (SampleCount>10000) or (Bins<1) or (Bins>512) then raise Exception.Create('Samples: 3 to 10000; bins/levels: 1 to 512');
 if (Name='plot') and (Length(Data)=4) then begin
 OriginalHold:=Hold; OriginalNew:=NewFigure; Hold:=True;
 try
 T:=''; for I:=4 to A.Count-1 do T+=', '+A[I];
 AdvancedCommand('plot',A[0]+', '+A[1]+T,Engine); AdvancedCommand('plot',A[2]+', '+A[3]+T,Engine);
 finally Hold:=OriginalHold; NewFigure:=OriginalNew end; Exit end;
 if AnsiMatchStr(Name,['plot','stem','stairs','bar','barh','area','fill','semilogx','semilogy','loglog']) and (Length(Data)>2) then raise Exception.Create('Use one or two data arguments for this plot, or matrix columns for multiple series');
 if (Name='scatter') and (Length(Data)>3) then raise Exception.Create('Use scatter(x,y,size) and the color property');
 if Name='polar' then begin PolarAxes:=True; EqualAxes:=True end;
 if Name='line' then begin if not HasCurves then NewFigure:=True; Curve(X,Y); Exit end;
 if (Data[0].FunctionRef<>nil) then begin
 if not AnsiMatchStr(Name,['plot','fplot','polar','tmparametric']) then raise Exception.Create('This plot requires numeric data');
 F1:=Data[0]; F2:=Scalar(0); Interval:=Vector([-10,10],Scalar(0));
 if Name='tmparametric' then begin if Length(Data)<3 then raise Exception.Create('Use tmparametric(fx,fy,[start end])'); F2:=Data[1]; Interval:=Data[2] end
 else if Length(Data)>1 then Interval:=Data[1];
 if not Interval.IsVector or (Length(Interval.Items)<>2) or (Interval.Items[0].V>=Interval.Items[1].V) then raise Exception.Create('Function interval must be an increasing pair');
 RequireReal(Interval); FnName:=FreshFunction(F1,'tm_plot_fn'); Fn2Name:=''; X:=Scalar(0); Y:=Scalar(0);
 try if Name='tmparametric' then begin if F2.FunctionRef=nil then raise Exception.Create('Y(t) must be a function'); Fn2Name:=FreshFunction(F2,'tm_plot_fn_y') end; SampleFunctions finally Engine.Undefine(FnName); if Fn2Name<>'' then Engine.Undefine(Fn2Name) end;
 Exit end;
 if Name='fplot' then raise Exception.Create('fplot requires a function reference');
 for I:=0 to High(Data) do RequireReal(Data[I]);
 if AnsiMatchStr(Name,['imagesc','contour']) then begin
 if (Name='contour') and (Length(Data) in [2,4]) then begin Numeric(Data[High(Data)],'Contour levels'); Bins:=Round(Data[High(Data)].V); if (Bins<1) or (Bins>512) then raise Exception.Create('Contour levels: 1 to 512'); SetLength(Data,Length(Data)-1) end;
 Z:=Data[High(Data)]; if Length(Data)=1 then begin X:=ArrayValue(1,Z.Cols); Y:=ArrayValue(1,Z.Rows); for I:=0 to Z.Cols-1 do X.Items[I]:=Scalar(I+1); for I:=0 to Z.Rows-1 do Y.Items[I]:=Scalar(I+1) end
 else if Length(Data)=3 then begin X:=Data[0]; Y:=Data[1] end else raise Exception.Create('Use '+Name+'(Z) or '+Name+'(x,y,Z)');
 ReverseY:=Name='imagesc'; MatrixField; Exit end;
 if Name='hist' then begin
 X:=Data[0]; if not X.IsVector or ((X.Rows>1) and (X.Cols>1)) or (Length(X.Items)=0) then raise Exception.Create('hist requires a nonempty vector'); if Length(Data)>1 then begin Numeric(Data[1],'Bin count'); Bins:=Round(Data[1].V); if (Bins<1) or (Bins>512) then raise Exception.Create('Bin count: 1 to 512') end;
 LowerBound:=At(X,0); UpperBound:=LowerBound; for I:=0 to High(X.Items) do begin LowerBound:=Min(LowerBound,At(X,I)); UpperBound:=Max(UpperBound,At(X,I)) end;
 if LowerBound=UpperBound then begin LowerBound-=0.5; UpperBound+=0.5 end; Step:=(UpperBound-LowerBound)/Bins; Y:=ArrayValue(1,Bins); Z:=ArrayValue(1,Bins); Z.D:=X.D;
 for I:=0 to Bins-1 do Z.Items[I]:=Scalar(LowerBound+(I+0.5)*Step);
 for I:=0 to High(X.Items) do begin J:=EnsureRange(Floor((At(X,I)-LowerBound)/Step),0,Bins-1); Y.Items[J].V+=1 end;
 X:=Z; SetLength(Data,2); Data[0]:=X; Data[1]:=Y;
 end;
 if Length(Data)=1 then begin
 Y:=Data[0]; N:=LengthOf(Y); if Y.IsVector and (Y.Rows>1) and (Y.Cols>1) then N:=Y.Rows;
 X:=ArrayValue(1,N); for I:=0 to N-1 do X.Items[I]:=Scalar(I+1);
 end else begin X:=Data[0]; Y:=Data[1]; N:=LengthOf(X); if (N=1) and Y.IsVector then N:=LengthOf(Y) end;
 if not HasCurves then begin if Length(Data)>1 then XScale:=Engine.PreferredScale(A[0]); if Length(Data)>1 then YScale:=Engine.PreferredScale(A[1]) else YScale:=Engine.PreferredScale(A[0]) end;
 if Name='barh' then begin V:=XScale; XScale:=YScale; YScale:=V end;
 if Name='scatter' then if Length(Data)>2 then begin Numeric(Data[2],'Scatter size'); MarkerSize:=Sqrt(Data[2].V); if (MarkerSize<=0) or (MarkerSize>40) then raise Exception.Create('Scatter size must be positive and at most 1600') end;
 if Name='hist' then begin XScale:=Engine.PreferredScale(A[0]); YScale:=1 end;
 if Name='fill' then begin if LengthOf(X)<3 then raise Exception.Create('fill requires at least three vertices'); Curve(X,Y,True,Face); Exit end;
 if Name='errorbar' then begin
 if not (Length(Data) in [3,4]) then raise Exception.Create('Use errorbar(x,y,error) or errorbar(x,y,lower,upper)'); E1:=Data[2]; E2:=E1; if Length(Data)=4 then E2:=Data[3];
 if not Compatible(E1,Y) or not Compatible(E2,Y) then raise Exception.Create('Error values require Y-axis units');
 if (LengthOf(E1)<>1) and (LengthOf(E1)<>N) or (LengthOf(E2)<>1) and (LengthOf(E2)<>N) then raise Exception.Create('Error vector length mismatch');
 end;
 NC:=1; if Y.IsVector and (Y.Rows>1) and (Y.Cols>1) then begin if Y.Rows=N then NC:=Y.Cols else if Y.Cols=N then NC:=Y.Rows else raise Exception.Create('Matrix dimensions do not match X') end;
 if X.IsVector and (X.Rows>1) and (X.Cols>1) then begin if not Y.IsVector or (X.Rows<>Y.Rows) or (X.Cols<>Y.Cols) then raise Exception.Create('Coordinate matrices must have equal dimensions'); N:=X.Rows; NC:=X.Cols end;
 XData:=X; Z:=Y; E1:=Column(E1,0,N); E2:=Column(E2,0,N); Horizontal:=Name='barh'; Stacked:=Mode='stacked';
 if AnsiMatchStr(Name,['semilogx','loglog']) then LogX:=True; if AnsiMatchStr(Name,['semilogy','loglog']) then LogY:=True;
 for J:=0 to NC-1 do begin
 GroupStart:=Length(Curves); Y:=Column(Z,J,N); Q:=Column(XData,J,N);
 if LengthOf(Y)<>N then raise Exception.Create('X and Y must have equal lengths');
 if NC>1 then begin case J mod 5 of 0:Color:='blue';1:Color:='red';2:Color:='green';3:Color:='magenta';4:Color:='cyan' end; Face:=Color end;
 if Name='polar' then begin
 if not Compatible(Q,Scalar(0)) then raise Exception.Create('Polar angles must be dimensionless radians');
 XUnit:=Y; YUnit:=Y; XScale:=YScale; SamplesX:=Y; SamplesY:=Y; SamplesX.Items:=Copy(Y.Items); SamplesY.Items:=Copy(Y.Items);
 for I:=0 to N-1 do begin SamplesX.Items[I].V:=At(Y,I)*Cos(At(Q,I)); SamplesY.Items[I].V:=At(Y,I)*Sin(At(Q,I)) end; Curve(SamplesX,SamplesY); EqualAxes:=True; Continue;
 end;
 if AnsiMatchStr(Name,['plot','scatter','semilogx','semilogy','loglog']) then begin Curve(Q,Y); Continue end;
 if Name='stairs' then begin
 SamplesX:=ArrayValue(1,2*N-1); SamplesY:=ArrayValue(1,2*N-1); SamplesX.D:=Q.D; SamplesY.D:=Y.D;
 for I:=0 to N-1 do begin SamplesX.Items[2*I]:=Q.Items[I]; SamplesY.Items[2*I]:=Y.Items[I]; if I<N-1 then begin SamplesX.Items[2*I+1]:=Q.Items[I+1]; SamplesY.Items[2*I+1]:=Y.Items[I] end end; Curve(SamplesX,SamplesY); Continue;
 end;
 if Name='area' then begin
 SamplesX:=ArrayValue(1,2*N); SamplesY:=ArrayValue(1,2*N); SamplesX.D:=Q.D; SamplesY.D:=Y.D;
 for I:=0 to N-1 do begin
 Base:=0; for K:=0 to J-1 do begin Previous:=Column(Z,K,N); Base+=At(Previous,I) end;
 SamplesX.Items[I]:=Q.Items[I]; SamplesX.Items[2*N-1-I]:=Q.Items[I]; SamplesY.Items[I]:=Scalar(Base+At(Y,I)); SamplesY.Items[2*N-1-I]:=Scalar(Base); SamplesY.Items[I].D:=Y.D; SamplesY.Items[2*N-1-I].D:=Y.D;
 end;
 Curve(SamplesX,SamplesY,True,Face); Continue end;
 if Name='errorbar' then Curve(Q,Y);
 for I:=0 to N-1 do begin
 V:=At(Q,I); Top:=At(Y,I); Base:=0; BW:=0.8;
 if N>1 then begin if I<N-1 then BW:=0.8*Abs(At(Q,I+1)-V) else BW:=0.8*Abs(V-At(Q,I-1)) end;
 if Name='hist' then BW:=Step;
 if Name='errorbar' then begin
 LowerBound:=At(E1,I); UpperBound:=At(E2,I); if (LowerBound<0) or (UpperBound<0) then raise Exception.Create('Errors must be nonnegative');
 X:=Q; Segment(V,Top-LowerBound,V,Top+UpperBound); Segment(V-BW*0.15,Top-LowerBound,V+BW*0.15,Top-LowerBound); Segment(V-BW*0.15,Top+UpperBound,V+BW*0.15,Top+UpperBound);
 end else if Name='stem' then begin X:=Q; Segment(V,0,V,Top) end
 else if AnsiMatchStr(Name,['bar','barh','hist']) then begin
 if Stacked then begin for K:=0 to J-1 do begin Previous:=Column(Z,K,N); if (At(Previous,I)>=0)=(Top>=0) then Base+=At(Previous,I) end; Top+=Base end
 else begin V+=BW*((J+0.5)/NC-0.5); BW/=NC end;
 X:=Q;
 if Horizontal then begin SamplesX:=X; X:=Y; Y:=SamplesX; Polygon([Base,Top,Top,Base],[V-BW/2,V-BW/2,V+BW/2,V+BW/2]); SamplesX:=X; X:=Y; Y:=SamplesX end
 else Polygon([V-BW/2,V+BW/2,V+BW/2,V-BW/2],[Base,Base,Top,Top]);
 end else raise Exception.Create('Unsupported plot data combination');
 end;
 end;
 finally A.Free end;
end;
