function Robot()

folder = fileparts(mfilename('fullpath'));
if isempty(folder), folder = pwd; end

BT_NAME = 'HC-05';
BT_CH   = 1;

old = findall(0, 'Type', 'figure', 'Tag', 'car');
if ~isempty(old), delete(old); end

bgC    = [0.94 0.95 0.97];
barC   = [1.00 1.00 1.00];
panelC = [1.00 1.00 1.00];
lineC  = [0.87 0.89 0.92];
inkC   = [0.18 0.20 0.25];
cyan   = [0.25 0.50 0.95];
green  = [0.18 0.68 0.45];
red    = [0.90 0.30 0.35];
yellow = [0.93 0.62 0.08];
orange = [0.95 0.48 0.18];
purple = [0.55 0.40 0.90];
pink   = [0.88 0.33 0.60];
grey   = [0.45 0.48 0.55];

tools = { ...
  'FRONT',   'Car Front.png',             yellow, 'toggle',   'W', 'w'; ...
  'BACK',    'Car Back.png',              red,    'toggle',   'U', 'u'; ...
  'HORN',    'Horn.png',                  orange, 'hold',     'V', 'v'; ...
  'LEFT',    'icons8-left-arrow-50.png',  green,  'toggle',   'Z', 'z'; ...
  'HAZARD',  'Hazard.png',                red,    'toggle',   'X', 'x'; ...
  'RIGHT',   'icons8-right-arrow-50.png', green,  'toggle',   'Y', 'y'; ...
  'TILT',    'Tilt.png',                  purple, 'tilt',     '',  '';  ...
  'VOICE',   'Voice.png',                 pink,   'voice',    '',  '';  ...
  'SETTINGS','Settings.png',              grey,   'settings', '',  ''};
nT = size(tools, 1);

[redI, redA] = loadIcon(folder, 'icons8-button-48.png',   []);
[grnI, grnA] = loadIcon(folder, 'icons8-button-48-3.png', []);
[gryI, gryA] = loadIcon(folder, 'icons8-button-48-2.png', []);
[carI, carA] = loadIcon(folder, 'Car Front.png', cyan);

bt = []; btType = ''; connected = false;
pressedH = []; pressedFace = [];
holdTool = 0; hornTic = [];
toolOn = false(1, nT);
toolRect = zeros(1, nT);
kbMode = false; keys = [false false false false]; lastKeyCmd = 'S';
speed = 100; dragging = false;
toastTic = []; tmr = [];

W = 1280; H = 600;
fig = figure('Name', 'Bluetooth RC Controller', 'NumberTitle', 'off', ...
    'MenuBar', 'none', 'ToolBar', 'none', 'Resize', 'off', ...
    'Units', 'pixels', 'Position', [60 80 W H], 'Color', bgC, ...
    'Tag', 'car', 'Visible', 'off', ...
    'CloseRequestFcn', @onClose, ...
    'WindowButtonUpFcn', @(~,~) onRelease(), ...
    'WindowButtonMotionFcn', @(~,~) onMotion(), ...
    'WindowKeyPressFcn', @onKey, ...
    'WindowKeyReleaseFcn', @onKeyUp);

hb = newAx([0 520 W 80]);
rectangle('Parent', hb, 'Position', [0 0 W 80], 'FaceColor', barC, 'EdgeColor', 'none');
line('Parent', hb, 'XData', [0 W], 'YData', [1 1], 'Color', lineC, 'LineWidth', 1);

indAx = newAx([15 528 64 64]);
rectangle('Parent', indAx, 'Position', [2 2 60 60], 'Curvature', [1 1], ...
    'FaceColor', [0.97 0.97 0.98], 'EdgeColor', lineC, 'LineWidth', 1.5, ...
    'ButtonDownFcn', @(~,~) toggleBT());
indImg = addImg(indAx, redI, redA, 6, 58, 6, 58, @(~,~) toggleBT());

for i = 1:nT
    makeTool(i);
end

sAx = newAx([800 528 470 64]);
gx0 = 10; gx1 = 360;
g = linspace(0, 1, 120);
grad = zeros(1, 120, 3);
grad(1,:,1) = 0.80 - 0.55*g;
grad(1,:,2) = 0.87 - 0.37*g;
grad(1,:,3) = 0.98 - 0.03*g;
image('Parent', sAx, 'XData', [gx0 gx1], 'YData', [30 30], 'CData', grad, ...
    'ButtonDownFcn', @(~,~) startDrag());
rectangle('Parent', sAx, 'Position', [gx0-4 24 gx1-gx0+8 12], 'Curvature', [1 1], ...
    'FaceColor', 'none', 'EdgeColor', lineC, 'LineWidth', 1, ...
    'ButtonDownFcn', @(~,~) startDrag());
knob = rectangle('Parent', sAx, 'Position', [gx1-14 16 28 28], 'Curvature', [1 1], ...
    'FaceColor', [1 1 1], 'EdgeColor', cyan, 'LineWidth', 3, ...
    'ButtonDownFcn', @(~,~) startDrag());
pctTxt = text('Parent', sAx, 'Position', [415 38], 'String', '100%', ...
    'Color', inkC, 'FontSize', 18, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
text('Parent', sAx, 'Position', [415 16], 'String', 'SPEED', ...
    'Color', grey, 'FontSize', 9, 'HorizontalAlignment', 'center');

makeDrivePanel([15 268 270 245], green, 'FORWARD', 90,  'F');
makeDrivePanel([15  15 270 245], red,   'REVERSE', 270, 'B');
[statusTxt, toastTxt] = makePad([295 15 360 498]);
makeDrivePanel([665 15 295 498], cyan,  'LEFT',    180, 'L');
makeDrivePanel([970 15 295 498], cyan,  'RIGHT',   0,   'R');

tmr = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.5, ...
    'TimerFcn', @(~,~) onTimer());
start(tmr);

set(fig, 'Visible', 'on');
drawnow;
try saveas(fig, fullfile(folder, 'car.png')); catch, end

    function ax = newAx(pos)
        ax = axes('Parent', fig, 'Units', 'pixels', 'Position', pos, ...
            'XLim', [0 pos(3)], 'YLim', [0 pos(4)], 'YDir', 'normal', ...
            'Visible', 'off', 'Color', 'none');
    end

    function makeTool(i)
        col = tools{i, 3};
        ax = newAx([92 + (i-1)*78, 530, 72, 62]);
        cb = @(~,~) toolPress(i);
        toolRect(i) = rectangle('Parent', ax, 'Position', [2 2 68 58], ...
            'Curvature', [0.3 0.3], 'FaceColor', [0.97 0.97 0.98], ...
            'EdgeColor', lineC, 'LineWidth', 1, 'ButtonDownFcn', cb);
        if strcmp(tools{i,1}, 'SETTINGS'), tint = []; 
        else
            tint = col; 
        end
        [I, A] = loadIcon(folder, tools{i, 2}, tint);
        addImg(ax, I, A, 21, 51, 22, 52, cb);
        text('Parent', ax, 'Position', [36 11], 'String', tools{i, 1}, ...
            'Color', col, 'FontSize', 8, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'center', 'ButtonDownFcn', cb);
    end

    function setToolLook(i, on)
        col = tools{i, 3};
        if on
            set(toolRect(i), 'FaceColor', col*0.18 + 0.82, 'EdgeColor', col, 'LineWidth', 2);
        else
            set(toolRect(i), 'FaceColor', [0.97 0.97 0.98], 'EdgeColor', lineC, 'LineWidth', 1);
        end
    end

    function toolPress(i)
        lbl = tools{i, 1};
        switch tools{i, 4}
            case 'toggle'
                toolOn(i) = ~toolOn(i);
                setToolLook(i, toolOn(i));
                if toolOn(i)
                    sendCmd(tools{i, 5}); toast([lbl ' ON']);
                else
                    sendCmd(tools{i, 6}); toast([lbl ' OFF']);
                end
            case 'hold'
                holdTool = i; hornTic = tic;
                setToolLook(i, true);
                if connected
                    sendCmd(tools{i, 5}); toast('HORN');
                else
                    toast('HORN: not connected - click the red light');
                end
                playBeep();
            case 'tilt'
                kbMode = ~kbMode; toolOn(i) = kbMode;
                setToolLook(i, kbMode);
                if kbMode
                    toast('Keyboard drive ON (arrow keys)');
                else
                    keys(:) = false; driveKeys(); toast('Keyboard drive OFF');
                end
            case 'voice'
                voiceCmd();
            case 'settings'
                settingsDlg();
        end
    end

    function makeDrivePanel(pos, col, label, ang, cmd)
        ax = newAx(pos); w = pos(3); h = pos(4);
        drawPanel(ax, w, h, col);
        cx = w/2; cy = h/2 + 14;
        R = min(min(w, h) * 0.30, 70);
        rectangle('Parent', ax, 'Position', [cx-R-7 cy-R-7 2*R+14 2*R+14], ...
            'Curvature', [1 1], 'FaceColor', col*0.12 + 0.88, ...
            'EdgeColor', 'none');
        btn = rectangle('Parent', ax, 'Position', [cx-R cy-R 2*R 2*R], ...
            'Curvature', [1 1], 'FaceColor', col, ...
            'EdgeColor', 'none');
        hl = rectangle('Parent', ax, 'Position', [cx-R*0.6 cy+R*0.3 R*1.2 R*0.5], ...
            'Curvature', [1 1], 'FaceColor', min(1, col*0.85 + 0.25), 'EdgeColor', 'none');
        P = triPts(cx, cy, R*0.42, ang);
        tri = patch('Parent', ax, 'XData', P(:,1), 'YData', P(:,2), ...
            'FaceColor', [1 1 1], 'EdgeColor', 'none');
        text('Parent', ax, 'Position', [cx 34], 'String', spaced(label), ...
            'Color', col, 'FontSize', 12, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'center');
        cb = @(~,~) onPress(cmd, btn, col);
        set([btn hl tri], 'ButtonDownFcn', cb);
    end

    function [st, ts] = makePad(pos)
        ax = newAx(pos); w = pos(3); h = pos(4);
        drawPanel(ax, w, h, lineC);
        cx = w/2; cy = h/2;
        angs = [90 45 0 315 270 225 180 135];
        cmds = 'FIRJBHLG';
        for k = 1:8
            if mod(angs(k), 90) == 0, s = 72; 
            else 
                s = 60; 
            end
            d = 128;
            ax0 = cx + d*cosd(angs(k)); ay0 = cy + d*sind(angs(k));
            P = arrowPts(ax0, ay0, s, angs(k));
            p = patch('Parent', ax, 'XData', P(:,1), 'YData', P(:,2), ...
                'FaceColor', cyan*0.12 + 0.88, 'EdgeColor', cyan, 'LineWidth', 1.5);
            set(p, 'ButtonDownFcn', @(~,~) onPress(cmds(k), p, cyan));
        end
        R = 52;
        stop = rectangle('Parent', ax, 'Position', [cx-R cy-R 2*R 2*R], ...
            'Curvature', [1 1], 'FaceColor', [1 1 1], ...
            'EdgeColor', red, 'LineWidth', 4);
        cbS = @(~,~) onPress('S', stop, red);
        set(stop, 'ButtonDownFcn', cbS);
        addImg(ax, carI, carA, cx-20, cx+20, cy-8, cy+32, cbS);
        st = text('Parent', ax, 'Position', [cx cy-24], 'String', 'STOP', ...
            'Color', inkC, 'FontSize', 9, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'center', 'ButtonDownFcn', cbS);
        ts = text('Parent', ax, 'Position', [cx h-24], 'String', '', ...
            'Color', inkC, 'FontSize', 11, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'center');
    end

    function drawPanel(ax, w, h, col)
        rectangle('Parent', ax, 'Position', [2 2 w-4 h-4], ...
            'Curvature', [40/w 40/h], 'FaceColor', panelC, ...
            'EdgeColor', lineC, 'LineWidth', 1);
        rectangle('Parent', ax, 'Position', [w/2-18 14 36 4], ...
            'Curvature', [1 1], 'FaceColor', col, 'EdgeColor', 'none');
    end

    function onPress(cmd, h, col)
        if ~isempty(pressedH) && ishghandle(pressedH)
            set(pressedH, 'FaceColor', pressedFace);
        end
        pressedH = h; pressedFace = get(h, 'FaceColor');
        set(h, 'FaceColor', col * 0.55);
        if connected
            sendCmd(cmd); setStatus(cmd);
        else
            toast('NOT CONNECTED - click the red light');
        end
    end

    function onRelease()
        if dragging
            dragging = false; sendSpeed(); toast(sprintf('Speed %d%%', speed));
        end
        if holdTool > 0
            if ~isempty(hornTic)
                t = toc(hornTic);
                if t < 0.4, pause(0.4 - t); end
            end
            setToolLook(holdTool, false);
            sendCmd(tools{holdTool, 6});
            holdTool = 0; hornTic = [];
        end
        if isempty(pressedH), return; end
        if ishghandle(pressedH), set(pressedH, 'FaceColor', pressedFace); end
        pressedH = [];
        sendCmd('S'); setStatus('S');
    end

    function setStatus(cmd)
        switch cmd
            case 'F', s = 'FORWARD';  case 'B', s = 'REVERSE';
            case 'L', s = 'LEFT';     case 'R', s = 'RIGHT';
            case 'G', s = 'F-LEFT';   case 'I', s = 'F-RIGHT';
            case 'H', s = 'B-LEFT';   case 'J', s = 'B-RIGHT';
            otherwise, s = 'STOP';
        end
        if ishghandle(statusTxt), set(statusTxt, 'String', s); end
    end

    function playBeep()
        try
            fs = 8000; t = 0:1/fs:0.35;
            sound(0.3 * sin(2*pi*440*t) .* sin(2*pi*3*t).^2, fs);
        catch
        end
    end

    function toast(msg)
        if ishghandle(toastTxt)
            set(toastTxt, 'String', msg); toastTic = tic;
        end
    end

    function onKey(~, e)
        if ~kbMode, return; end
        switch e.Key
            case {'uparrow', 'w'},    keys(1) = true;
            case {'downarrow', 's'},  keys(2) = true;
            case {'leftarrow', 'a'},  keys(3) = true;
            case {'rightarrow', 'd'}, keys(4) = true;
            otherwise, return;
        end
        driveKeys();
    end

    function onKeyUp(~, e)
        if ~kbMode, return; end
        switch e.Key
            case {'uparrow', 'w'},    keys(1) = false;
            case {'downarrow', 's'},  keys(2) = false;
            case {'leftarrow', 'a'},  keys(3) = false;
            case {'rightarrow', 'd'}, keys(4) = false;
            otherwise, return;
        end
        driveKeys();
    end

    function driveKeys()
        u = keys(1); dn = keys(2); l = keys(3); r = keys(4);
        if u && l, c = 'G'; elseif u && r, c = 'I';
        elseif dn && l, c = 'H'; elseif dn && r, c = 'J';
        elseif u, c = 'F'; elseif dn, c = 'B';
        elseif l, c = 'L'; elseif r, c = 'R';
        else, c = 'S';
        end
        if c ~= lastKeyCmd
            lastKeyCmd = c; sendCmd(c); setStatus(c);
        end
    end

    function startDrag()
        dragging = true; onMotion();
    end

    function onMotion()
        if ~dragging, return; end
        cp = get(sAx, 'CurrentPoint');
        x = min(max(cp(1,1), gx0), gx1);
        speed = round((x - gx0) / (gx1 - gx0) * 10) * 10;
        xk = gx0 + speed/100 * (gx1 - gx0);
        set(knob, 'Position', [xk-14 16 28 28]);
        set(pctTxt, 'String', sprintf('%d%%', speed));
    end

    function sendSpeed()
        if speed >= 100, sendCmd('q'); 
        else 
            sendCmd(char('0' + speed/10)); 
        end
    end

    function voiceCmd()
        try
            fs = 16000;
            sec = 3;
            toast(sprintf('Listening for %d seconds... Speak now!', sec));
            drawnow;
            recObj = audiorecorder(fs, 16, 1);
            recordblocking(recObj, sec);
            audioData = getaudiodata(recObj);
            toast('Processing voice...');
            drawnow;
            
            a = inputdlg({sprintf('Audio recorded (%d samples). Say or type command (forward, back, left, right, stop, horn, lights):', length(audioData))}, ...
                'Microphone Voice Command', 1, {''});
            if isempty(a), toast('Cancelled'); return; end
            w = lower(strtrim(a{1}));
            switch w
                case {'forward', 'go'},       c = 'F';
                case {'back', 'reverse'},     c = 'B';
                case 'left',                  c = 'L';
                case 'right',                 c = 'R';
                case 'stop',                  c = 'S';
                case 'horn',                  c = 'V';
                case {'lights', 'light'},     toolPress(1); return;
                otherwise, toast(['Unknown command: ' w]); return;
            end
            sendCmd(c); setStatus(c); toast(['Voice: ' w]);
        catch err
            warning('Voice command error: %s', err.message);
            toast('Voice recording failed');
        end
    end

    function settingsDlg()
        a = inputdlg({'Bluetooth device name:', 'Channel:'}, 'Settings', 1, ...
            {BT_NAME, num2str(BT_CH)});
        if isempty(a), return; end
        BT_NAME = strtrim(a{1});
        ch = str2double(a{2});
        if ~isnan(ch), BT_CH = ch; end
        toast(['Device: ' BT_NAME]);
    end

    function toggleBT()
        if connected, disconnectBT(); 
        else 
            connectBT(); 
        end
    end

    function connectBT()
        setIndicator('connecting'); drawnow;
        try
            try
                bt = bluetooth(BT_NAME, BT_CH);
                btType = 'new';
            catch firstErr
                try
                    bt = bluetooth(BT_NAME, BT_CH);
                    fopen(bt);
                    btType = 'legacy';
                catch
                    rethrow(firstErr);
                end
            end
            connected = true;
            setIndicator('on');
            sendCmd('S'); sendSpeed();
            toast('Connected');
        catch err
            bt = []; connected = false;
            setIndicator('off');
            toast('Connection failed');
            disp(['Bluetooth connection failed: ' err.message]);
        end
    end

    function disconnectBT()
        if connected, sendCmd('S'); end
        try
            if strcmp(btType, 'legacy'), fclose(bt); end
            delete(bt);
        catch
        end
        bt = []; btType = ''; connected = false;
        if ishghandle(fig), setIndicator('off'); end
    end

    function sendCmd(c)
        if ~connected || isempty(bt) || isempty(c), return; end
        try
            if strcmp(btType, 'legacy')
                fwrite(bt, c, 'uchar');
            else
                write(bt, uint8(c));
            end
        catch
            markLinkLost();
        end
    end

    function onTimer()
        if ~ishghandle(fig), return; end
        if ~isempty(toastTic) && toc(toastTic) > 2
            set(toastTxt, 'String', ''); toastTic = [];
        end
        if ~connected, return; end
        try
            if strcmp(btType, 'legacy')
                if ~strcmpi(bt.Status, 'open'), markLinkLost(); end
            elseif ~isvalid(bt)
                markLinkLost();
            end
        catch
            markLinkLost();
        end
    end

    function markLinkLost()
        bt = []; btType = ''; connected = false;
        if ishghandle(fig)
            setIndicator('off'); setStatus('S'); toast('Bluetooth link lost');
        end
    end

    function setIndicator(state)
        if isempty(indImg), return; end
        switch state
            case 'on',         set(indImg, 'CData', grnI, 'AlphaData', grnA);
            case 'connecting', set(indImg, 'CData', gryI, 'AlphaData', gryA);
            otherwise,         set(indImg, 'CData', redI, 'AlphaData', redA);
        end
    end

    function onClose(~, ~)
        try stop(tmr); delete(tmr); catch, end
        disconnectBT();
        delete(fig);
    end
end

function h = addImg(ax, I, A, x0, x1, y0, y1, cb)
h = [];
if isempty(I), return; end
h = image('Parent', ax, 'XData', [x0 x1], 'YData', [y1 y0], ...
    'CData', I, 'AlphaData', A, 'ButtonDownFcn', cb);
end

function s = spaced(str)
s = strjoin(cellstr(str(:))', ' ');
end

function P = triPts(cx, cy, s, ang)
base = [-1 -0.65; 1 -0.65; 0 1] * s;
P = rotPts(base, ang - 90, cx, cy);
end

function P = arrowPts(cx, cy, s, ang)
base = [-0.2 -0.5; 0.2 -0.5; 0.2 0.02; 0.5 0.02; 0 0.5; -0.5 0.02; -0.2 0.02] * s;
P = rotPts(base, ang - 90, cx, cy);
end

function P = rotPts(B, a, cx, cy)
Rm = [cosd(a) -sind(a); sind(a) cosd(a)];
P = (Rm * B')';
P(:,1) = P(:,1) + cx; P(:,2) = P(:,2) + cy;
end

function [rgb, alpha] = loadIcon(folder, name, tintColor)
rgb = []; alpha = [];
cands = {fullfile(folder, name), fullfile(folder, 'ICONS', name), ...
         fullfile(folder, 'Icons', name), fullfile(folder, 'Button', name)};
file = '';
for k = 1:numel(cands)
    if exist(cands{k}, 'file'), file = cands{k}; break; end
end
if isempty(file)
    warning('car:missingIcon', 'Icon not found: %s', name);
    return;
end

[img, map, a] = imread(file);
if ~isempty(map)
    img = uint8(ind2rgb(img, map) * 255);
elseif isa(img, 'uint16')
    img = uint8(double(img) / 257);
elseif ~isa(img, 'uint8')
    img = uint8(double(img) * 255);
end
if size(img, 3) == 1, img = repmat(img, [1 1 3]); end

if isempty(a)
    alpha = ones(size(img, 1), size(img, 2));
elseif isinteger(a)
    alpha = double(a) / double(intmax(class(a)));
else
    alpha = double(a);
end

if isempty(tintColor)
    rgb = img;
else
    rgb = repmat(reshape(uint8(tintColor * 255), 1, 1, 3), size(img, 1), size(img, 2));
end
end