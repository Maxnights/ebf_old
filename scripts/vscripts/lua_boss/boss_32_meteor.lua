--[[ ============================================================================================================
    Author: Rook
    Date: April 06, 2015
    Called when Chaos Meteor is cast.
    Additional parameters: keys.LandTime, keys.TravelSpeed, keys.VisionDistance, keys.EndVisionDuration, and
        keys.BurnDuration

    modified by FrenchDeath to the actual stage for Boss usage
================================================================================================================= ]]
if boss_meteor == nil then
    print ( '[boss_meteor] creating boss_meteor' )
    boss_meteor = {}
    boss_meteor.__index = boss_meteor
    boss_meteor.midas_gold_on_round = 0
    boss_meteor._round = 1
end

function boss_meteor:SetRoundNumer(round)
    boss_meteor._round = round
    print (boss_meteor._round)
end

function meteor_on_spell_start(keys)
    local caster = keys.caster
    if not caster or caster:IsNull() then return end
    
    local caster_point = caster:GetAbsOrigin()
    local target_point = keys.target_points[1]
    
    local caster_point_temp = Vector(caster_point.x, caster_point.y, 0)
    local target_point_temp = Vector(target_point.x, target_point.y, 0)
    
    local point_difference_normalized = (target_point_temp - caster_point_temp):Normalized()
    local velocity_per_second = point_difference_normalized * keys.TravelSpeed
    
    local meteor_fly_original_point = (target_point - (velocity_per_second * keys.LandTime)) + Vector (0, 0, 500)
    local chaos_meteor_fly_particle_effect = ParticleManager:CreateParticle("particles/units/heroes/hero_invoker/invoker_chaos_meteor_fly.vpcf", PATTACH_ABSORIGIN, caster)
    ParticleManager:SetParticleControl(chaos_meteor_fly_particle_effect, 0, meteor_fly_original_point)
    ParticleManager:SetParticleControl(chaos_meteor_fly_particle_effect, 1, target_point)
    ParticleManager:SetParticleControl(chaos_meteor_fly_particle_effect, 2, Vector(1.3, 0, 0))
    ParticleManager:ReleaseParticleIndex(chaos_meteor_fly_particle_effect)
    
    local travel_distance = 1000
    if keys.ability and not keys.ability:IsNull() then
        travel_distance = keys.ability:GetLevelSpecialValueFor("travel_distance", 0)
    end
    
    Timers:CreateTimer({
        endTime = keys.LandTime,
        callback = function()
            if not caster or caster:IsNull() then return end
            
            local chaos_meteor_dummy_unit = CreateUnitByName("npc_dummy_blank", target_point, false, nil, nil, caster:GetTeam())
            chaos_meteor_dummy_unit:AddAbility("boss_meteor")
            local chaos_meteor_unit_ability = chaos_meteor_dummy_unit:FindAbilityByName("boss_meteor")
            if chaos_meteor_unit_ability ~= nil then
                chaos_meteor_unit_ability:SetLevel(1)
                chaos_meteor_unit_ability:ApplyDataDrivenModifier(chaos_meteor_dummy_unit, chaos_meteor_dummy_unit, "meteor_property", {duration = -1})
            end

            local fire_aura_duration = 5
            if GetMapName() == "epic_boss_fight_impossible" or GetMapName() == "epic_boss_fight_challenger" or GetMapName() == "epic_boss_fight_nightmare" or GetMapName() == "epic_boss_fight_hard" then
                fire_aura_duration = 7
            end
            
            for _,unit in pairs ( Entities:FindAllByName( "npc_dota_hero*")) do
                if unit and not unit:IsNull() and unit:GetTeamNumber() == DOTA_TEAM_GOODGUYS and unit:IsAlive() then
                    -- Безопасное урезание здоровья живым героям
                    local new_hp = math.max(1, unit:GetHealth() / 2)
                    unit:SetHealth(new_hp)
                    if keys.ability and not keys.ability:IsNull() then
                        keys.ability:ApplyDataDrivenModifier(caster, unit, "fire_aura_debuff", {duration = fire_aura_duration})
                    end
                end
            end
            
            chaos_meteor_dummy_unit.invoker_chaos_meteor_parent_caster = caster
            local chaos_meteor_duration = 0.1
            
            local endTime = GameRules:GetGameTime() + chaos_meteor_duration
            Timers:CreateTimer({
                callback = function()
                    if GameRules:GetGameTime() > endTime then
                        Timers:CreateTimer({
                            endTime = keys.EndVisionDuration,
                            callback = function()
                                if chaos_meteor_dummy_unit and not chaos_meteor_dummy_unit:IsNull() then
                                    chaos_meteor_dummy_unit:SetDayTimeVisionRange(0)
                                    chaos_meteor_dummy_unit:SetNightTimeVisionRange(0)
                                    chaos_meteor_dummy_unit:ForceKill(true)
                                end
                            end
                        })
                        return 
                    else 
                        return .03
                    end
                end
            })
        end
    })
end

function money_and_exp_gain(keys)
    if boss_meteor._round < 35 then
        if keys.caster:GetUnitName() == "npc_dota_boss32_trueform" or keys.caster:GetUnitName() == "npc_dota_boss32_trueform_h" or keys.caster:GetUnitName() == "npc_dota_boss32_trueform_vh" then
            for _,unit in pairs ( Entities:FindAllByName( "npc_dummy_blank")) do
                if unit and not unit:IsNull() and unit:GetTeamNumber() == DOTA_TEAM_NEUTRALS then
                    unit:ForceKill(true)
                end
            end
            local caster = keys.caster
            for _,unit in pairs ( Entities:FindAllByName( "npc_dota_hero*")) do
                if unit and not unit:IsNull() and unit:GetTeamNumber() == DOTA_TEAM_GOODGUYS then
                    unit:AddExperience (18000, 0, false, false)
                    if GameRules._NewGamePlus == true then
                        unit:AddExperience (180000, 0, false, false)
                    end
                end
            end

            local gold = 0
			local PlayerNumber = HeroList:GetActiveHeroCount()
            local GoldMultiplier = (((PlayerNumber)+0.56)/1.8)*0.17
            if GetMapName() == "epic_boss_fight_impossible" or GetMapName() == "epic_boss_fight_challenger" or GetMapName() == "epic_boss_fight_nightmare" then
                gold = 2500 * GoldMultiplier
            else
                gold = 3000 * GoldMultiplier
            end
            for i=0,10,1 do
                local newItem = CreateItem( "item_bag_of_gold", nil, nil )
                newItem:SetPurchaseTime( 0 )
                newItem:SetCurrentCharges( gold )
                local drop = CreateItemOnPositionSync( caster:GetAbsOrigin(), newItem )
                local dropTarget = caster:GetAbsOrigin() + RandomVector( RandomFloat( 50, 350 ) )
                newItem:LaunchLoot( true, 300, 0.75, dropTarget )
            end
        end
    end
end