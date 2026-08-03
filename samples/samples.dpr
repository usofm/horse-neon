program samples;

{$APPTYPE CONSOLE}

uses
  Horse,
  Horse.Neon,
  Neon.Core.Persistence,
  Neon.Core.Types,
  System.SysUtils;

type
  TUser = class
  private
    FId: Integer;
    FName: string;
    FEmail: string;
  published
    property Id: Integer read FId write FId;
    property Name: string read FName write FName;
    property Email: string read FEmail write FEmail;
  end;

  //Todo , support record
  TContact=record

  end;

begin
  // Register Horse.Neon middleware
  THorse.Use(Horse.Neon.Neon());

  // POST endpoint: Deserialize JSON body directly to TUser class via Neon
  THorse.Post('/users',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TNextProc)
    var
      LUser: TUser;
    begin
      LUser := Req.BodyAs<TUser>;
      try
        Writeln('Received User: ' + LUser.Name + ' (' + LUser.Email + ')');
        LUser.Id := 100;
        Res.Send<TUser>(LUser).Status(THTTPStatus.Created);
        LUser := nil;
      finally
        FreeAndNil(LUser);
      end;
    end);

  // GET endpoint: Return object as JSON via Neon RTTI
  THorse.Get('/users/:id',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TNextProc)
    var
      LUser: TUser;
    begin
      LUser := TUser.Create;
      LUser.Id := Req.Params.Field('id').AsInteger;
      LUser.Name := 'John Doe';
      LUser.Email := 'john.doe@example.com';
      Res.Send<TUser>(LUser);
    end);

  Writeln('Server running on port 9000...');
  THorse.Listen(9000);
end.
