# Walkthrough: Horse.Neon Middleware

## What was created


A single-unit middleware (~180 lines) that integrates **delphi-neon** as the JSON serialization engine for Horse. It is a **drop-in replacement** for `Horse.Jhonson`.

## Design Decisions

### 1. Same contract as jhonson
The middleware follows the exact same pattern as [Horse.Jhonson.pas](file:///C:/apps_delphi/compo/jhonson/src/Horse.Jhonson.pas):
- **Request**: Parses JSON body into `TJSONValue`, stores via `Req.Body(LJSON)`
- **Response**: Serializes `Res.Content` to JSON string in `RawWebResponse.Content`

This ensures that migrating from jhonson is a one-line change in the `uses` clause.

### 2. Dual serialization path (inspired by WiRL)
Following the pattern from [TWiRLObjectProvider](file:///C:/apps_delphi/Comp12/WiRL/Source/Core/WiRL.Core.MessageBody.Default.pas#L408-L422):
- **`TJSONValue` descendants** → `.ToJSON` directly (no RTTI overhead)
- **Any other `TObject`** → `TNeon.ObjectToJSONString(obj, config)` (full RTTI serialization)

This is the key advantage over jhonson: you can `Res.Send<TUser>(LUser)` and the middleware will automatically serialize your object to JSON via Neon RTTI.

### 3. Configurable via `INeonConfiguration`
Inspired by [TWiRLConfigurationNeon.GetNeonConfig](file:///C:/apps_delphi/Comp12/WiRL/Source/Core/WiRL.Configuration.Neon.pas#L144-L150), the Neon configuration is passed once at middleware creation and reused across all requests (thread-safe: `INeonConfiguration` is read-only after creation).

### 4. `BodyAs<T>` class helper
Provides typed deserialization: `Req.BodyAs<TUser>` returns a fully populated `TUser` instance via `TNeon.JSONToObject<T>`.

## Migration from jhonson

```diff
 uses
-  Horse, Horse.Jhonson;
+  Horse, Horse.Neon;

 begin
-  THorse.Use(Jhonson);
+  THorse.Use(Neon);
   // or with custom config:
   // THorse.Use(Neon(TNeonConfiguration.Default.SetMemberCase(TNeonCase.CamelCase)));
```

## Usage Examples

### Basic setup
```pascal
uses Horse, Horse.Neon;

begin
  THorse.Use(Neon);  // Default: TNeonConfiguration.Default (PascalCase)
  THorse.Listen(9000);
end.
```

### With custom Neon configuration
```pascal
uses Horse, Horse.Neon, Neon.Core.Persistence, Neon.Core.Types;

begin
  THorse.Use(Neon(
    TNeonConfiguration.Default
      .SetMemberCase(TNeonCase.CamelCase)        // camelCase keys
      .SetVisibility([mvPublished])               // only published properties
      .SetIgnoreFieldPrefix(True)                 // strip F prefix from fields
  ));
```

### POST with typed deserialization
```pascal
THorse.Post('/users',
  procedure(Req: THorseRequest; Res: THorseResponse; Next: TNextProc)
  var
    LUser: TUser;
  begin
    LUser := Req.BodyAs<TUser>;   // Neon deserializes JSON → TUser
    try
      LUser.Id := GenerateId;
      Res.Send<TUser>(LUser)       // Middleware serializes TUser → JSON
           .Status(THTTPStatus.Created);
      LUser := nil;                // Transfer ownership to Horse
    finally
      LUser.Free;                  // Safely frees LUser if exception occurs before Send
    end;
  end);
```

### GET returning objects as JSON
```pascal
THorse.Get('/users/:id',
  procedure(Req: THorseRequest; Res: THorseResponse; Next: TNextProc)
  var
    LUser: TUser;
  begin
    LUser := TUser.Create;
    LUser.Id := Req.Params.Field('id').AsInteger;
    LUser.Name := 'Hamyar';
    Res.Send<TUser>(LUser);
    // Middleware auto-serializes → {"Id":42,"Name":"Hamyar"}
  end);
```

## Build Requirements

Add the Neon source path to your Delphi project search path:
```
C:\apps_delphi\Comp12\WiRL\Libs\Neon\Source
```

## Verification

- Manual compilation required in Delphi IDE with Neon source in the search path
- No automated tests were added in this change (Horse test infrastructure uses jhonson)
