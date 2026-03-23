// =======================
// LOCAL STORAGE BINDING
// =======================

@val external localStorage: Js.t<{..}> = "localStorage"
@send external getItem: (Js.t<{..}>, string) => Js.null<string> = "getItem"
@send external setItem: (Js.t<{..}>, string, string) => unit = "setItem"

// =======================
// EMOJIS
// =======================

let initialEmojis = [
  "🍎", "🚀", "👻", "💎",
  "👾", "🐱", "🌈", "🔥",
  "🍎", "🚀", "👻", "💎",
  "👾", "🐱", "🌈", "🔥",
]

// =======================
// SHUFFLE SAFE
// =======================

let shuffle = array => {
  let result = Array.copy(array)
  let len = Array.length(result)

  for i in 0 to len - 1 {
    let j = Js.Math.random_int(0, len - 1)

    switch (Belt.Array.get(result, i), Belt.Array.get(result, j)) {
    | (Some(valI), Some(valJ)) =>
        let _ = Belt.Array.set(result, i, valJ)
        let _ = Belt.Array.set(result, j, valI)
        ()
    | _ => ()
    }
  }

  result
}

// =======================
// STATUS
// =======================

type status =
  | Idle
  | Playing
  | Paused
  | Won

// =======================
// COMPONENT
// =======================

@react.component
let make = () => {
  let (cards, setCards) = React.useState(_ => initialEmojis)
  let (flippedIndices, setFlippedIndices) = React.useState(_ => [])
  let (matchedIndices, setMatchedIndices) = React.useState(_ => [])
  let (status, setStatus) = React.useState(_ => Idle)
  let (seconds, setSeconds) = React.useState(_ => 0)
  let (isChecking, setIsChecking) = React.useState(_ => false)

  // =======================
  // BEST TIME
  // =======================

  let (bestTime, setBestTime) =
    React.useState(_ =>
      switch getItem(localStorage, "bestTime")->Js.Nullable.toOption {
      | Some(value) =>
          Int.fromString(value)->Belt.Option.getWithDefault(0)
      | None => 0
      }
    )

  // =======================
  // CHRONO
  // =======================

  React.useEffect1(() => {
    if status == Playing {
      let id =
        Js.Global.setInterval(
          () => setSeconds(prev => prev + 1),
          1000,
        )

      Some(() => Js.Global.clearInterval(id))
    } else {
      None
    }
  }, [status])

  // =======================
  // VICTOIRE
  // =======================

  React.useEffect1(() => {
    if
      Array.length(matchedIndices) == Array.length(cards)
      && Array.length(cards) > 0
    {
      setStatus(_ => Won)

      if bestTime == 0 || seconds < bestTime {
        setBestTime(_ => seconds)
        setItem(localStorage, "bestTime", Int.toString(seconds))
      }
    }

    None
  }, [matchedIndices])

  // =======================
  // COMPARAISON
  // =======================

  React.useEffect1(() => {
    if Array.length(flippedIndices) == 2 {
      setIsChecking(_ => true)

      let first = flippedIndices[0]
      let second = flippedIndices[1]

      switch (Belt.Array.get(cards, first), Belt.Array.get(cards, second)) {
      | (Some(card1), Some(card2)) =>
          if card1 == card2 {
            setMatchedIndices(prev =>
              Array.concat(prev, [first, second])
            )
            setFlippedIndices(_ => [])
            setIsChecking(_ => false)
            None
          } else {
            let timer =
              Js.Global.setTimeout(
                () => {
                  setFlippedIndices(_ => [])
                  setIsChecking(_ => false)
                },
                1000,
              )

            Some(() => Js.Global.clearTimeout(timer))
          }
      | _ =>
          setFlippedIndices(_ => [])
          setIsChecking(_ => false)
          None
      }
    } else {
      None
    }
  }, [flippedIndices])

  // =======================
  // START
  // =======================

  let handleStart = () => {
    setCards(_ => shuffle(initialEmojis))
    setFlippedIndices(_ => [])
    setMatchedIndices(_ => [])
    setSeconds(_ => 0)
    setStatus(_ => Playing)
  }

  // =======================
  // RENDER
  // =======================

  <div className="container">
    <h1 className="title">{React.string("Memory Pro")}</h1>

    <div className="controls">
      <div className="timer">
        {React.string("Temps : " ++ Int.toString(seconds) ++ "s")}
      </div>

      <div className="best">
        {React.string("Meilleur : " ++ Int.toString(bestTime) ++ "s")}
      </div>

      {status == Idle || status == Won
        ? <button className="btn start" onClick={_ => handleStart()}>
            {React.string(status == Won ? "Rejouer" : "Démarrer")}
          </button>
        : <>
            <button
              className="btn stop"
              onClick={_ =>
                setStatus(prev =>
                  prev == Playing ? Paused : Playing
                )
              }>
              {React.string(status == Playing ? "Pause" : "Reprendre")}
            </button>

            <button
              className="btn reset"
              onClick={_ => handleStart()}>
              {React.string("Reset")}
            </button>
          </>
      }
    </div>

    {status == Won
      ? <div className="win-message">
          {React.string("Gagné en " ++ Int.toString(seconds) ++ "s !")}
        </div>
      : React.null}

    <div className={status == Playing ? "grid" : "grid disabled"}>
      {cards
       ->Belt.Array.mapWithIndex((index, emoji) => {
         let isVisible =
           flippedIndices
           ->Belt.Array.has(index, (a, b) => a == b)
           || matchedIndices
              ->Belt.Array.has(index, (a, b) => a == b)

         <div
           key={Int.toString(index)}
           className={isVisible ? "card flipped" : "card"}
           onClick={_ => {
             if
               status == Playing
               && !isVisible
               && Array.length(flippedIndices) < 2
               && !isChecking
             {
               setFlippedIndices(prev =>
                 Array.concat(prev, [index])
               )
             }
           }}>
           {React.string(isVisible ? emoji : "?")}
         </div>
       })
       ->React.array}
    </div>
  </div>
}
