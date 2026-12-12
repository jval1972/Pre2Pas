unit sys_win;

interface

procedure ClearInterface(var Dest: IInterface);

implementation

procedure ClearInterface(var Dest: IInterface);
var
  P: Pointer;
begin
  if Dest <> nil then
  begin
    P := Pointer(Dest);
    Pointer(Dest) := nil;
    IInterface(P)._Release;
  end;
end;

end.
