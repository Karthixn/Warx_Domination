-- config/weapons.lua
-- Weapon / attachment / ammo / utility / armor price tables. Consumed by the shop
-- (Phase 2) and the free starter loadout. Prices are Battle Points.
--
-- Only the free starter loadout is wired in Phase 0/1; the catalog below is the
-- schema the Phase 2 shop will validate against.

Weapons = {}

-- Free loadout granted on every spawn (no cost, no level gate).
Weapons.StarterLoadout = {
    { name = 'WEAPON_PISTOL',      ammo = 60 },
    { name = 'WEAPON_KNIFE',       ammo = 0  },
}

-- Purchasable catalog. minLevel gates unlocks (Phase 5 enforces levels; Phase 2
-- reads minLevel = 1 as "always available").
Weapons.Catalog = {
    weapon = {
        { id = 'WEAPON_COMBATPISTOL',  label = 'Combat Pistol', price = 150,  minLevel = 1, ammo = 60  },
        { id = 'WEAPON_MICROSMG',      label = 'Micro SMG',     price = 400,  minLevel = 1, ammo = 120 },
        { id = 'WEAPON_CARBINERIFLE',  label = 'Carbine Rifle', price = 900,  minLevel = 3, ammo = 150 },
        { id = 'WEAPON_PUMPSHOTGUN',   label = 'Pump Shotgun',  price = 600,  minLevel = 2, ammo = 40  },
        { id = 'WEAPON_SNIPERRIFLE',   label = 'Sniper Rifle',  price = 1200, minLevel = 5, ammo = 30  },
    },
    ammo = {
        { id = 'ammo_pistol', label = 'Pistol Ammo', price = 40, minLevel = 1, amount = 60 },
        { id = 'ammo_rifle',  label = 'Rifle Ammo',  price = 60, minLevel = 1, amount = 90 },
    },
    attachment = {
        { id = 'COMPONENT_AT_SCOPE_MACRO',   label = 'Scope',      price = 200, minLevel = 2 },
        { id = 'COMPONENT_AT_AR_FLSH',       label = 'Flashlight', price = 100, minLevel = 1 },
    },
    utility = {
        { id = 'WEAPON_GRENADE',  label = 'Grenade',  price = 150, minLevel = 2, ammo = 1 },
        { id = 'GADGET_PARACHUTE', label = 'Parachute', price = 80, minLevel = 1 },
    },
    armor = {
        { id = 'armor_50',  label = 'Light Armor', price = 120, minLevel = 1, value = 50  },
        { id = 'armor_100', label = 'Heavy Armor', price = 250, minLevel = 1, value = 100 },
    },
}
