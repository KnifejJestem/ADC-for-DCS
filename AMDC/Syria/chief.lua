-- Platoon1 = PLATOON:New("blue_ca_unit", 10, "M1A2 SEPv3 Abrams Platoon")
-- Platoon1:AddMissionCapability({AUFTRAG.Type.GROUNDATTACK, AUFTRAG.Type.CAPTUREZONE}, 90)

-- FS13 = SQUADRON:New("fa18c_squadron", 4, "F/A-18C Squadron")
-- FS13:SetGrouping(2)                      -- Two-ships. Good to have a wingmen.
-- FS13:SetModex(100)                       -- Onboard numbers are 100, 101, ...
-- FS13:SetCallsign(CALLSIGN.Aircraft.Ford) -- Call sign is Ford.
-- FS13:SetRadio(260)                       -- Squadon communicates on 260 MHz AM.
-- FS13:SetSkill(AI.Skill.EXCELLENT)        -- These guy are really good.
-- FS13:SetMissionRange(300)
-- FS13:AddMissionCapability({AUFTRAG.Type.ORBIT, AUFTRAG.Type.INTERCEPT, AUFTRAG.Type.CAP, AUFTRAG.Type.ESCORT}, 90)
-- FS13:AddMissionCapability({AUFTRAG.Type.ALERT5})

-- A10CAS = SQUADRON:New("a10c_squadron", 4, "A-10C II Squadron")
--     :SetGrouping(2)
--     :SetModex(200)
--     :SetCallsign(CALLSIGN.Aircraft.Pig)
--     :SetRadio(270)
--     :SetSkill(AI.Skill.EXCELLENT)
--     :SetMissionRange(300)
--     :AddMissionCapability({AUFTRAG.Type.BAI, AUFTRAG.Type.CAS, AUFTRAG.Type.CASENHANCED, AUFTRAG.Type.STRAFING}, 90)
--     :AddMissionCapability({AUFTRAG.Type.ALERT5})

-- F16SEAD = SQUADRON:New("f16cm_squadron", 4, "F-16CM BLK.50 Squadron")
--     :SetGrouping(2)
--     :SetModex(200)
--     :SetCallsign(CALLSIGN.Aircraft.Boar)
--     :SetRadio(280)
--     :SetSkill(AI.Skill.EXCELLENT)
--     :SetMissionRange(100)
--     :AddMissionCapability({AUFTRAG.Type.SEAD}, 90)
--     :AddMissionCapability({AUFTRAG.Type.ALERT5})

-- BrigadeIncirlik = BRIGADE:New(STATIC:FindByName("Warehouse Incirlik-1"):GetName(), "Incirlik Brigade")
-- AirwingIncirlik = AIRWING:New(STATIC:FindByName("Warehouse Incirlik-1"):GetName(), "Incirlik Airwing")

-- if BrigadeIncirlik == nil then
-- end
-- BrigadeIncirlik:AddPlatoon(Platoon1)
-- if AirwingIncirlik == nil then
-- end
-- AirwingIncirlik:AddSquadron(FS13)
-- AirwingIncirlik:AddSquadron(A10CAS)
-- AirwingIncirlik:AddSquadron(F16SEAD)

-- AirwingIncirlik:NewPayload("fa18c_cap_loadout", 100, {AUFTRAG.Type.ORBIT, AUFTRAG.Type.INTERCEPT, AUFTRAG.Type.CAP, AUFTRAG.Type.ESCORT}, 80)
-- AirwingIncirlik:NewPayload("a10c_cas_loadout", 100, {AUFTRAG.Type.BAI, AUFTRAG.Type.CAS, AUFTRAG.Type.CASENHANCED, AUFTRAG.Type.STRAFING}, 80)
-- AirwingIncirlik:NewPayload("f16cm_sead_loadout", 100, {AUFTRAG.Type.SEAD}, 80)

-- Agents = SET_GROUP:New():FilterPrefixes({"Blue EWR", "Blue", "Aerial"}):FilterStart()

-- Chief = CHIEF:New(coalition.side.BLUE, Agents)

-- Chief:SetTacticalOverviewOn()
-- Chief:SetStrategy(CHIEF.Strategy.TOTALWAR)
-- Chief:AddBrigade(BrigadeIncirlik)
-- Chief:AddAirwing(AirwingIncirlik)
-- Chief:__Start(1)

-- for i=1, #Opszones do
--     Chief:AddStrategicZone(Opszones[i])
-- end
-- function Chief:OnAfterNewContact(From, Event, To, Contact)

--     -- Gather info of contact.
--     local ContactName = Chief:GetContactName(Contact)
--     local ContactType = Chief:GetContactTypeName(Contact)
--     local ContactThreat = Chief:GetContactThreatlevel(Contact)

--     -- Text message.
--     local text = string.format("Detected NEW contact: Name=%s, Type=%s, Threat Level=%d", ContactName, ContactType,
--         ContactThreat)
--     -- Show message in log file.
--     env.info(text)
-- end

-- Redcassq = SQUADRON:New("su25tm_squadron", 2, "Su-25TM Squadron")
--     :SetGrouping(2)
--     :SetModex(300)
--     :SetCallsign(CALLSIGN.Aircraft.Bear)
--     :SetRadio(300)
--     :SetSkill(AI.Skill.EXCELLENT)
--     :SetMissionRange(200)
--     :AddMissionCapability({AUFTRAG.Type.CAS, AUFTRAG.Type.CASENHANCED, AUFTRAG.Type.STRAFING}, 90)
--     :AddMissionCapability({AUFTRAG.Type.ALERT5})

-- Hatayairwing = AIRWING:New(STATIC:FindByName("Hatay"):GetName(), "Hatay Airwing")
-- if Hatayairwing == nil then
-- end
-- Hatayairwing:AddSquadron(Redcassq)

-- Agents = SET_GROUP:New():FilterPrefixes({"Red EWR", "Red", "Red Aerial"}):FilterStart()

-- Redchief = CHIEF:New(coalition.side.RED, Agents)

-- Redchief:SetTacticalOverviewOn()
-- Redchief:SetStrategy(CHIEF.Strategy.TOTALWAR)
-- Redchief:AddAirwing(Hatayairwing)
-- Redchief:__Start(1)

-- for i=1, #Opszones do
--     Redchief:AddStrategicZone(Opszones[i])
-- end

