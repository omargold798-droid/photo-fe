local p,u,v,r=game:GetService("Players"),game:GetService("UserInputService"),game:GetService("VirtualInputManager"),game:GetService("RunService")
local lp,cam,on,dist,busy,seen=p.LocalPlayer,workspace.CurrentCamera,false,45,false,{}
local g=Instance.new("ScreenGui",lp:WaitForChild("PlayerGui"));g.Name,g.ResetOnSpawn="PHOTO_FE",false
local f=Instance.new("Frame",g);f.Size,f.Position,f.BackgroundColor3,f.Active,f.Draggable=UDim2.fromOffset(220,105),UDim2.new(0.5,-110,0.5,-52),Color3.fromRGB(15,15,15),true,true
Instance.new("UICorner",f).CornerRadius=UDim.new(0,10);local s=Instance.new("UIStroke",f);s.Color=Color3.new(1,1,1);s.Thickness=1.2
local b=Instance.new("TextButton",f);b.Size,b.Position,b.Text,b.BackgroundColor3,b.TextColor3,b.Font,b.TextSize=UDim2.fromOffset(200,38),UDim2.fromOffset(10,12),"auto shoot photo: OFF",Color3.fromRGB(30,30,30),Color3.new(1,1,1),Enum.Font.GothamBold,13
Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
local l=Instance.new("TextLabel",f);l.Size,l.Position,l.Text,l.BackgroundTransparency,l.TextColor3,l.Font,l.TextSize=UDim2.fromOffset(200,28),UDim2.fromOffset(10,58),"المسافة: 45 | RightShift",1,Color3.new(1,1,1),Enum.Font.GothamBold,11
b.MouseButton1Click:Connect(function() on=not on;b.Text=on and "auto shoot photo: ON" or "auto shoot photo: OFF";b.BackgroundColor3=on and Color3.new(1,1,1) or Color3.fromRGB(30,30,30);b.TextColor3=on and Color3.new(0,0,0) or Color3.new(1,1,1) end)
u.InputBegan:Connect(function(i,gp) if not gp and i.KeyCode==Enum.KeyCode.RightShift then f.Visible=not f.Visible end end)
local function mainPart(m) return m and (m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Torso") or m:FindFirstChild("UpperTorso") or m:FindFirstChild("Head") or m:FindFirstChildWhichIsA("BasePart")) end
local function isPlr(m) for _,x in ipairs(p:GetPlayers()) do if x.Character==m then return true end end return false end
local function isCop(m) local n=string.lower(m.Name) return n:find("police") or n:find("cop") or n:find("security") or n:find("guard") or n:find("شرط") or n:find("امن") or n:find("أمن") end
local function click() local vp=cam.ViewportSize;v:SendMouseMoveEvent(vp.X*.5,vp.Y*.5,game);v:SendMouseButtonEvent(vp.X*.5,vp.Y*.5,0,true,game,1);task.wait(.04);v:SendMouseButtonEvent(vp.X*.5,vp.Y*.5,0,false,game,1) end
task.spawn(function() while g.Parent do if not busy then local c=lp.Character;local hrp=c and c:FindFirstChild("HumanoidRootPart");local hum=c and c:FindFirstChildOfClass("Humanoid")
if hrp and hum and hum.Health>0 then local pr=OverlapParams.new();pr.FilterType=Enum.RaycastFilterType.Exclude;pr.FilterDescendantsInstances={c}
local npcs,done,cop={}, {}, false
for _,x in ipairs(workspace:GetPartBoundsInRadius(hrp.Position,dist,pr)) do local m=x:FindFirstAncestorOfClass("Model")
if m and not done[m] and not isPlr(m) then local h=m:FindFirstChildOfClass("Humanoid");local mp=mainPart(m)
if h and h.Health>0 and mp then done[m]=true;local d=(mp.Position-hrp.Position).Magnitude
if isCop(m) and d<=35 then cop=true elseif d<=dist and d>1 then table.insert(npcs,{m=m,p=mp,d=d}) end end end end
if cop then on=false;b.Text="auto shoot photo: OFF";b.BackgroundColor3=Color3.fromRGB(30,30,30);b.TextColor3=Color3.new(1,1,1);hrp.CFrame=hrp.CFrame*CFrame.new(0,2,-65);hrp.AssemblyLinearVelocity=Vector3.zero
elseif on and #npcs>0 then local rem={};for _,z in ipairs(npcs) do if not seen[z.m] then table.insert(rem,z) end end
if #rem==0 then table.clear(seen);rem=npcs end;table.sort(rem,function(a,b) return a.d<b.d end);local t=rem[1];busy=true;local back=hrp.CFrame
hrp.Anchored=true;hrp.CFrame=CFrame.lookAt(t.p.Position+Vector3.new(0,1.5,2.5),t.p.Position);task.wait(.15);click();seen[t.m]=true;task.wait(.12)
hrp.CFrame=back;hrp.AssemblyLinearVelocity=Vector3.zero;hrp.AssemblyAngularVelocity=Vector3.zero;hrp.Anchored=false;task.wait(.9);busy=false end end end;task.wait(.35) end end)
