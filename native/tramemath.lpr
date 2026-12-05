program TrameMath;
{$mode objfpc}{$H+}
uses cthreads, Interfaces, Forms, MainForm;
var Window:TCalcForm;
begin Application.Title:='TrameMath'; Application.Initialize;

Application.CreateForm(TCalcForm,Window); Application.Run end.
