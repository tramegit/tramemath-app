// Scalar root finding and adaptive 15-point Gauss-Kronrod quadrature.
function IterativeBuiltin(const Name:string; const Args:TQuantities; Callback:TFunctionCall; out Value:TQuantity):Boolean;
const Nodes:array[0..7] of Double=(0.9914553711208126,0.9491079123427585,0.8648644233597691,0.7415311855993944,0.5860872354676911,0.4058451513773972,0.2077849550078985,0);
 WK:array[0..7] of Double=(0.02293532201052922,0.06309209262997855,0.1047900103222502,0.1406532597155259,0.1690047266392679,0.1903505780647854,0.2044329400752989,0.2094821410847278);
 WG:array[0..3] of Double=(0.1294849661688697,0.2797053914892766,0.3818300505051189,0.4179591836734694);
var A,B,Q,Y,Input,OutUnit:TQuantity; X0,X1,F0,F1,Fmid,Mid,Delta,SignValue,Integral:Double;
 I,Evaluations:Integer; HaveUnit:Boolean;
 function F(X:Double):Double;
 var Parameters:TQuantities; Z:TQuantity;
 begin
  Inc(Evaluations); if Evaluations>20000 then raise Exception.Create(Name+' evaluation limit exceeded');
  SetLength(Parameters,1); Parameters[0]:=Input; Parameters[0].V:=X; Z:=Callback(Args[0].FunctionName,Parameters);
  RequireScalar(Z); RequireReal(Z);
  if not HaveUnit then begin OutUnit:=Z; HaveUnit:=True end
  else if not Compatible(Z,OutUnit) then raise Exception.Create('Integrand changes physical dimension');
  if IsNan(Z.V) or IsInfinite(Z.V) then raise Exception.Create('Non-finite function value'); Result:=Z.V
 end;
 function Integrate(L,R,AbsTol:Double; Depth:Integer):Double;
 var H,C,G,K,S,E:Double; J:Integer;
 begin
  H:=(R-L)/2; C:=L+H; S:=F(C); K:=WK[7]*S; G:=WG[3]*S;
  for J:=0 to 6 do begin S:=F(C-H*Nodes[J])+F(C+H*Nodes[J]); K+=WK[J]*S; if Odd(J) then G+=WG[J div 2]*S end;
  K*=H; G*=H; E:=Abs(K-G);
  if E<=Max(AbsTol,1e-6*Abs(K)) then Exit(K);
  if Depth>=24 then raise Exception.Create('quadgk did not converge within subdivision limit');
  Result:=Integrate(L,C,AbsTol/2,Depth+1)+Integrate(C,R,AbsTol/2,Depth+1)
 end;
begin
 Result:=(Name='fzero') or (Name='quadgk'); if not Result then Exit;
 if ((Name='fzero') and (Length(Args)<>2)) or ((Name='quadgk') and (Length(Args)<>3)) then raise Exception.Create(Name+' requires a function and numeric bounds');
 if (Args[0].FunctionRef=nil) or not Assigned(Callback) then raise Exception.Create(Name+' requires a function handle');
 Evaluations:=0; HaveUnit:=False; Input:=Scalar(0);
 if Name='fzero' then begin
  Q:=Args[1]; RequireReal(Q); Input.D:=Q.D;
  if EntryCount(Q)=2 then begin X0:=ColumnEntry(Q,0).V; X1:=ColumnEntry(Q,1).V; F0:=F(X0); F1:=F(X1) end
  else if not Q.IsVector then begin
   X0:=Q.V; F0:=F(X0); if F0=0 then begin Value:=Input; Value.V:=X0; Exit end;
   Delta:=Max(0.01,Abs(X0)*0.01); X1:=X0+Delta; F1:=F(X1);
   for I:=1 to 50 do begin
    if (F0=0) or (F1=0) or ((F0<0)<>(F1<0)) then Break;
    X0:=Q.V-Delta; X1:=Q.V+Delta; F0:=F(X0); F1:=F(X1); Delta*=2
   end
  end else raise Exception.Create('fzero requires a scalar guess or a two-point bracket');
  if F0=0 then Mid:=X0 else if F1=0 then Mid:=X1 else begin
   if (F0<0)=(F1<0) then raise Exception.Create('fzero requires opposite signs at the bracket endpoints');
   for I:=1 to 200 do begin
    Mid:=X0+(X1-X0)/2; Fmid:=F(Mid);
    if (Fmid=0) or (Abs(X1-X0)<=4e-15*Max(1,Abs(Mid))) then Break;
    if (Fmid<0)=(F0<0) then begin X0:=Mid; F0:=Fmid end else begin X1:=Mid; F1:=Fmid end
   end;
   if I=200 then raise Exception.Create('fzero did not converge')
  end; Value:=Input; Value.V:=Mid
 end else begin
  A:=Args[1]; B:=Args[2]; RequireScalar(A); RequireScalar(B); RequireReal(A); RequireReal(B); AlignZeroDimensions(A,B);
  if not Compatible(A,B) then raise Exception.Create('Integration bounds have incompatible units');
  Input.D:=A.D; X0:=A.V; X1:=B.V;
  Integral:=Integrate(X0,X1,1e-10,0); Value:=Scalar(Integral);
  for I:=0 to High(Value.D) do Value.D[I]:=Input.D[I]+OutUnit.D[I]
 end
end;
