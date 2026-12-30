%% primes COPIES: how many primes there are in 200 pieces of the numbers to 2,000,000.
-module(primes).
-export([main/1]).

main([Copies]) ->
    Me = self(),
    Workers = [spawn(fun() -> work(Me) end) || _ <- lists:seq(1, list_to_integer(Copies))],
    Rest = lists:foldl(fun(Worker, [Piece | More]) -> Worker ! Piece, More end, lists:seq(0, 199), Workers),
    io:format("~p~n", [gather(200, Rest, 0)]),
    halt().

gather(0, _, All) -> All;
gather(Left, Rest, All) ->
    receive
        {Worker, Found} ->
            case Rest of
                [Piece | More] -> Worker ! Piece, gather(Left - 1, More, All + Found);
                [] -> gather(Left - 1, [], All + Found)
            end
    end.

work(Main) ->
    receive Piece -> Main ! {self(), count(Piece * 10000, (Piece + 1) * 10000, 0)} end,
    work(Main).

count(End, End, Found) -> Found;
count(N, End, Found) when N < 2 -> count(N + 1, End, Found);
count(N, End, Found) -> count(N + 1, End, Found + prime(N, 2)).

prime(N, D) when D * D > N -> 1;
prime(N, D) when N rem D =:= 0 -> 0;
prime(N, D) -> prime(N, D + 1).
