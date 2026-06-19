local M = {}

local jobs = {} -- id -> { handle, cleanup }
local seq = 0
local active = 0

-- Register an in-flight job. opts.cleanup is run on cancel_all. Returns its id.
function M.register(handle, opts)
  seq = seq + 1
  local id = seq
  jobs[id] = { handle = handle, cleanup = opts and opts.cleanup }
  active = active + 1
  return id
end

function M.finish(id)
  if jobs[id] then
    jobs[id] = nil
    active = active - 1
  end
end

function M.count()
  return active
end

-- Kill all in-flight jobs and run their cleanups.
function M.cancel_all()
  for id, job in pairs(jobs) do
    if job.handle then
      pcall(function()
        job.handle:kill("sigterm")
      end)
    end
    if job.cleanup then
      pcall(job.cleanup)
    end
    jobs[id] = nil
  end
  active = 0
end

-- Whether a new request may start, honoring cfg.max_in_flight (nil = unlimited).
function M.can_start(cfg)
  local cap = cfg.max_in_flight
  return cap == nil or active < cap
end

return M
