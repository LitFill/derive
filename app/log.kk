//========================================
// Verbose logging effect
//========================================
// Shared by the CLI and the derivation pipeline, so both report through the
// same levels.

module app/log

pub effect verbose-logging
  fun log-v(level : int, msg : string) : ()

pub fun log-info(msg)  log-v(1, "[ info  ] " ++ msg)
pub fun log-debug(msg) log-v(2, "[ debug ] " ++ msg)
pub fun log-error(msg) log-v(0, "[ error ] " ++ msg)
pub fun log-trace(msg) log-v(3, "[ trace ] " ++ msg)

// level: 0 = errors only, 1 = info, 2 = debug, 3 = trace
pub fun verbose-logging(level : int, action : () -> <console,verbose-logging|e> ()) : <console|e> ()
  with fun log-v(lvl, msg)
    if lvl <= level then msg.println
  action()