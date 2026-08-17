# Case Watcher README

This directory contains two helper scripts for automatically monitoring your queue and resubmitting your E3SM case when no job is present.

## Files

- `watch_case_submit.sh`
  - Runs in a loop.
  - Checks your queue every 6 hours.
  - If no jobs are found for your user, it runs `./case.submit` in:
    - `/lcrc/group/e3sm/ac.sfeng1/E3SM_Simulations/2026071616_20TR_BGCv3LNDATM_ne30pg2_f09_oEC60to30v3/case_scripts`

- `start_case_watch.sh`
  - Starts `watch_case_submit.sh` in the background with `nohup`.
  - Writes the watcher PID to a file so you can find and stop it later.

## Recommended Way To Run

Use `tmux` or `screen` on a login node.

`tmux` example:

```bash
tmux new -s e3sm_watch
bash /home/ac.sfeng/runscript/e3sm_job_watch/start_case_watch.sh
```

Detach from `tmux` with:

```bash
Ctrl-b d
```

Reattach later with:

```bash
tmux attach -t e3sm_watch
```

You can also use `screen` if you prefer:

```bash
screen -S e3sm_watch
bash /home/ac.sfeng/runscript/e3sm_job_watch/start_case_watch.sh
```

## How To Start

Run:

```bash
bash /home/ac.sfeng/runscript/e3sm_job_watch/start_case_watch.sh
```

This will:

1. Start the watcher in the background.
2. Validate that it actually stayed running.
3. Create a PID file:
  - `/home/ac.sfeng/runscript/e3sm_job_watch/watch_case_submit.pid`
4. Write launch output to:
  - `/home/ac.sfeng/runscript/e3sm_job_watch/logs/watch_case_submit.launch.log`

## What The Watcher Does

Every 6 hours, the watcher:

1. Checks your current queue status.
2. If at least one job is queued or running for your user, it does nothing.
3. If no jobs are found, it changes into the case directory and runs:

```bash
./case.submit
```

It also uses a lock file so only one watcher instance can run at a time.

## Optional Queue User Override

If your queue username differs from your login username, set `QUEUE_USER` when starting:

```bash
QUEUE_USER=ac.sfeng bash /home/ac.sfeng/runscript/e3sm_job_watch/start_case_watch.sh
```

This controls the `squeue -u ...` check used to decide whether to submit.

## Logs

Main watcher log:

 - `/home/ac.sfeng/runscript/e3sm_job_watch/logs/watch_case_submit.log`

Launch log:

- `/home/ac.sfeng/runscript/e3sm_job_watch/logs/watch_case_submit.launch.log`

To follow the main log live:

```bash
tail -f /home/ac.sfeng/runscript/e3sm_job_watch/logs/watch_case_submit.log
```

## Change Watch Interval While Active

If a watcher is already running and you want a new interval (for example 2 hours), restart it.

1. Stop the current watcher:

```bash
kill "$(cat /home/ac.sfeng/runscript/e3sm_job_watch/watch_case_submit.pid)"
```

2. Start again with a new interval in seconds:

```bash
INTERVAL_SECONDS=7200 bash /home/ac.sfeng/runscript/e3sm_job_watch/start_case_watch.sh
```

3. Confirm the new interval in the log:

```bash
tail -n 20 /home/ac.sfeng/runscript/e3sm_job_watch/logs/watch_case_submit.log
```

You should see a line like:

```text
watcher started; queue_user=...; checking every 7200 seconds
```

## How To Stop

If the PID file exists, stop the watcher with:

```bash
kill "$(cat /home/ac.sfeng/runscript/e3sm_job_watch/watch_case_submit.pid)"
```

Confirm it stopped:

```bash
ps -fp "$(cat /home/ac.sfeng/runscript/e3sm_job_watch/watch_case_submit.pid)"
```

If it does not stop cleanly, force-stop by PID:

```bash
kill -9 "$(cat /home/ac.sfeng/runscript/e3sm_job_watch/watch_case_submit.pid)"
```

If you still see `another watcher is already running`, clear any process holding the lock file:

```bash
fuser /home/ac.sfeng/runscript/e3sm_job_watch/watch_case_submit.lock
kill $(fuser /home/ac.sfeng/runscript/e3sm_job_watch/watch_case_submit.lock 2>/dev/null)
```

Then remove a stale PID file if needed:

```bash
rm -f /home/ac.sfeng/runscript/e3sm_job_watch/watch_case_submit.pid
```

If the process is already gone, `ps` will show nothing useful and you can remove the PID file manually if you want.

## Notes

- Run the scripts with `bash ...` rather than `./script.sh`.
- The watcher logs your `sq`-style queue view, but uses `squeue -h -u $USER` when available for the actual automation decision.
- The default check interval is 6 hours (`21600` seconds).

## Optional Manual Test

If you want to test more quickly, you can start the watcher with a shorter interval:

```bash
INTERVAL_SECONDS=300 bash /home/ac.sfeng/runscript/e3sm_job_watch/watch_case_submit.sh
```

That checks every 5 minutes instead of every 6 hours.
