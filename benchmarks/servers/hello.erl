%% hello PORT COPIES: answers "Hello, world" for as long as somebody asks.
-module(hello).
-export([main/1]).

%% Erlang uses all processors that it may, by itself.
main([Port, _Copies]) ->
    {ok, Listener} = gen_tcp:listen(list_to_integer(Port),
        [binary, {packet, raw}, {active, false}, {reuseaddr, true}, {nodelay, true}, {backlog, 4096}, {ip, {127, 0, 0, 1}}]),
    accept(Listener).

accept(Listener) ->
    {ok, Connection} = gen_tcp:accept(Listener),
    Process = spawn(fun() -> receive go -> talk(Connection, <<>>) end end),
    ok = gen_tcp:controlling_process(Connection, Process),
    Process ! go,
    accept(Listener).

talk(Connection, Have) ->
    case gen_tcp:recv(Connection, 0) of
        {ok, Got} ->
            All = <<Have/binary, Got/binary>>,
            Before = byte_size(All) - 4,
            case All of
                <<_:Before/binary, "\r\n\r\n">> ->
                    gen_tcp:send(Connection, <<"HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: 13\r\n\r\nHello, world\n">>),
                    talk(Connection, <<>>);
                _ -> talk(Connection, All)
            end;
        _ -> gen_tcp:close(Connection)
    end.
