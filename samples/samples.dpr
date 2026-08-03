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

  TContact = record
    Phone: string;
    Address: string;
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

  // POST endpoint: Deserialize and send TContact record using THorseNeonRequestHelper & THorseNeonResponseHelper
  THorse.Post('/contacts',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TNextProc)
    var
      LContact: TContact;
    begin
      LContact := Req.BodyAsRecord<TContact>; // Deserializes JSON -> TContact record
      Writeln('Received Contact: ' + LContact.Phone + ', ' + LContact.Address);
      LContact.Phone := '+1-555-0199';
      Res.SendRecord<TContact>(LContact).Status(THTTPStatus.Created); // Sends record as JSON
    end);

  Writeln('Server running on port 9000...');
  THorse.Listen(9000);
end.
