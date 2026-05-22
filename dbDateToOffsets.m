function [day, dayfrac] = dbDateToOffsets(presence, Resolution_m, debug)
% dbDateToOffsets
% -------------------------------------------------------------------------
% Replacement for missing helper used by visPresence.
% Converts MATLAB datenums (days since year 0) into:
%   day      = integer day numbers (floored datenums)
%   dayfrac  = fractional part of the day (time of day)
%
% Inputs:
%   presence     - array of MATLAB datenums
%   Resolution_m - plotting resolution in minutes (unused but kept for compatibility)
%   debug        - logical flag (unused)
%
% Outputs:
%   day, dayfrac
% -------------------------------------------------------------------------

if nargin < 2
    Resolution_m = [];
end
if nargin < 3
    debug = false;
end

day = floor(presence);
dayfrac = presence - day;

end
