#!/usr/bin/env python3
"""A keyboard with a mouse in it, from Google's Bluetooth program Bumble, for tests by hand. README.md says how.

    bumble_keys.py le PORT [WORDS]          an imitated adapter for the bench on this port, and a keyboard with Bluetooth LE near it
    bumble_keys.py classic PORT [WORDS]     a classic keyboard, on the adapter of serve.omg at this port

WORDS, with commas between them: what the keyboard can do for a person (show, yesno, type; none without one of them),
"wrong" (its person says no), "legacy" and "old" (from before Secure Connections, and from before Bluetooth 2.1), "private" (an
address that changes), "calls" (it calls the computer, which knows it already), "plug" (then it says that it wants to
be forgotten), "keys=FILE" (it remembers the computer there), "debug". A number that it wants comes from the standard input.
"""
import asyncio
import logging
import sys

from bumble import hci, hid
from bumble.controller import Controller
from bumble.core import UUID, AdvertisingData, PhysicalTransport
from bumble.device import Device, DeviceConfiguration
from bumble.gatt import (
    GATT_BATTERY_LEVEL_CHARACTERISTIC, GATT_BATTERY_SERVICE, GATT_HID_CONTROL_POINT_CHARACTERISTIC,
    GATT_HID_INFORMATION_CHARACTERISTIC, GATT_HUMAN_INTERFACE_DEVICE_SERVICE, GATT_PROTOCOL_MODE_CHARACTERISTIC,
    GATT_REPORT_CHARACTERISTIC, GATT_REPORT_MAP_CHARACTERISTIC, GATT_REPORT_REFERENCE_DESCRIPTOR,
    Characteristic, CharacteristicValue, Descriptor, Service)
from bumble.hci import Address
from bumble.host import Host
from bumble.keys import JsonKeyStore
from bumble.link import LocalLink
from bumble.pairing import PairingConfig, PairingDelegate
from bumble.sdp import DataElement as E
from bumble.sdp import ServiceAttribute as A
from bumble.transport import open_transport

COMPUTER = '00:11:22:33:44:55'
WORDS = sys.argv[3].split(',') if len(sys.argv) > 3 else []
ABLE = next((n for word, n in {'show': 0, 'yesno': 1, 'type': 2}.items() if word in WORDS), 3)
KEYS = next((w[5:] for w in WORDS if w.startswith('keys=')), None)

# Message 1 is a keyboard with five lights, message 2 a mouse with a wheel.
DESCRIPTION = bytes.fromhex(
    '05010906a1018501050719e029e715002501750195088102950175088101950675081500256505071900296581'
    '00950575010508190129059102950175039101c0'
    '05010902a10185020901a1000509190129031500250195037501810295017505810305010930093109381581257f750895038106c0c0')
TYPED = [(1, bytes([2, 0, 4, 5, 0, 0, 0, 0])), (1, bytes(8)), (2, bytes([1, 5, 0xFB, 1])), (2, bytes(4))]


def say(*what):
    print('PEER', *what, flush=True)


async def line():
    return (await asyncio.get_event_loop().run_in_executor(None, sys.stdin.readline)).strip()


class Person(PairingDelegate):
    async def compare_numbers(self, number, digits):
        say('compares', f'{number:06}')
        return 'wrong' not in WORDS

    async def get_number(self):
        say('wants a number')
        return int(await line())

    async def get_string(self, max_length):
        say('wants a number')
        return await line()

    async def display_number(self, number, digits):
        say('shows', f'{number:06}')

    async def confirm(self, auto=False):
        return True


def follow(device):
    def connected(c):
        say('connected', c.peer_address)
        c.on('connection_encryption_change', lambda: say('encrypted', c.encryption))
        c.on('pairing', lambda keys: say('paired'))
        c.on('pairing_failure', lambda why: say('pairing failed', why))
        c.on('connection_authentication', lambda: say('authenticated'))
        c.on('disconnection', lambda why: say('disconnected', why))
    device.on('connection', connected)


async def le(port):
    link = LocalLink()
    async with await open_transport(f'tcp-server:_:{port}') as wire:
        ours = Controller('computer', host_source=wire.source, host_sink=wire.sink, link=link, public_address=COMPUTER)
        # The imitated adapter says it can do this, and then does not.
        ours.le_features &= ~hci.LeFeatureMask.LE_EXTENDED_ADVERTISING
        ours.random_address = ours.public_address
        theirs = Controller('keyboard', link=link, public_address='66:77:88:99:AA:BB')
        d = Device(host=Host(theirs, theirs), config=DeviceConfiguration(
            name='Bumble keys', address=Address('F0:F1:F2:F3:F4:F5'), irk=bytes(range(16)), le_privacy_enabled='private' in WORDS))
        d.pairing_config_factory = lambda c: PairingConfig(
            sc='legacy' not in WORDS, mitm=ABLE != 3, bonding=True, delegate=Person(PairingDelegate.IoCapability(ABLE)))
        if KEYS:
            d.config.keystore = 'JsonKeyStore:' + KEYS
            d.keystore = JsonKeyStore.from_device(d, KEYS)
        if 'legacy' in WORDS:
            # Bumble 0.0.236 does not find the key that it has given out itself.
            finds = d.host.long_term_key_provider

            async def key(handle, rand, ediv):
                found = await finds(handle, rand, ediv)
                known = [] if found else await d.keystore.get_all()
                return known[0][1].ltk_central.value if known else found
            d.host.long_term_key_provider = key

        def ref(number, kind):
            return Descriptor(GATT_REPORT_REFERENCE_DESCRIPTOR, Descriptor.READABLE, bytes([number, kind]))
        P, C = Characteristic.Properties, Characteristic
        secret = C.READABLE | C.READ_REQUIRES_ENCRYPTION
        keyboard = C(GATT_REPORT_CHARACTERISTIC, P.READ | P.WRITE | P.NOTIFY, secret | C.WRITEABLE, bytes(8), [ref(1, 1)])
        mouse = C(GATT_REPORT_CHARACTERISTIC, P.READ | P.NOTIFY, secret, bytes(4), [ref(2, 1)])
        lights = C(GATT_REPORT_CHARACTERISTIC, P.READ | P.WRITE | P.WRITE_WITHOUT_RESPONSE, C.READABLE | C.WRITEABLE,
                   CharacteristicValue(read=lambda c: bytes(1), write=lambda c, v: say('lights', v.hex())), [ref(1, 2)])
        d.add_services([
            Service(GATT_HUMAN_INTERFACE_DEVICE_SERVICE, [
                C(GATT_PROTOCOL_MODE_CHARACTERISTIC, P.READ, C.READABLE, bytes([1])),
                C(GATT_HID_INFORMATION_CHARACTERISTIC, P.READ, C.READABLE, bytes([0x11, 1, 0, 3])),
                C(GATT_HID_CONTROL_POINT_CHARACTERISTIC, P.WRITE_WITHOUT_RESPONSE, C.WRITEABLE, bytes([0])),
                C(GATT_REPORT_MAP_CHARACTERISTIC, P.READ, secret, DESCRIPTION), keyboard, mouse, lights]),
            Service(GATT_BATTERY_SERVICE, [C(GATT_BATTERY_LEVEL_CHARACTERISTIC, P.READ | P.NOTIFY, C.READABLE, bytes([87]))])])
        d.advertising_data = bytes(AdvertisingData([
            (AdvertisingData.COMPLETE_LOCAL_NAME, b'Bumble keys'), (AdvertisingData.APPEARANCE, bytes([0xC1, 3])),
            (AdvertisingData.INCOMPLETE_LIST_OF_16_BIT_SERVICE_CLASS_UUIDS, bytes([0x12, 0x18])), (AdvertisingData.FLAGS, bytes([5]))]))
        await d.power_on()
        follow(d)
        say('is ready')
        await d.start_advertising(auto_restart=True)
        while True:
            await asyncio.sleep(1)
            for c in list(d.connections.values()):
                if c.is_encrypted:
                    for number, message in TYPED:
                        await d.notify_subscribers(keyboard if number == 1 else mouse, message)


def records():
    def number(n):
        return E.uuid(UUID.from_16_bits(n))

    def channel(psm):
        return E.sequence([E.sequence([number(0x100), E.unsigned_integer_16(psm)]), E.sequence([number(0x11)])])
    return {0x10001: [
        A(0, E.unsigned_integer_32(0x10001)), A(1, E.sequence([number(0x1124)])), A(4, channel(0x11)), A(5, E.sequence([number(0x1002)])),
        A(9, E.sequence([E.sequence([number(0x1124), E.unsigned_integer_16(0x111)])])), A(0xD, E.sequence([channel(0x13)])),
        A(0x100, E.text_string(b'Bumble classic')), A(0x200, E.unsigned_integer_16(0x100)), A(0x202, E.unsigned_integer_8(0xC0)),
        A(0x204, E.boolean(True)), A(0x205, E.boolean(True)),
        A(0x206, E.sequence([E.sequence([E.unsigned_integer_8(0x22), E.text_string(DESCRIPTION)])]))]}


async def classic(port):
    async with await open_transport(f'tcp-client:127.0.0.1:{port}') as wire:
        config = DeviceConfiguration(
            name='Bumble classic', address=Address('F0:F1:F2:F3:F4:F5'), classic_enabled=True, le_enabled=False, class_of_device=0x0025C0,
            classic_ssp_enabled='old' not in WORDS, classic_sc_enabled=False)
        if KEYS:
            config.keystore = 'JsonKeyStore:' + KEYS
        d = Device.from_config_with_hci(config, wire.source, wire.sink)
        d.pairing_config_factory = lambda c: PairingConfig(
            sc=False, mitm=ABLE != 3, bonding=True, delegate=Person(PairingDelegate.IoCapability(ABLE)))
        d.sdp_service_records = records()
        keyboard = hid.Device(d)
        keyboard.on('interrupt_data', lambda b: say('lights', b.hex()))
        keyboard.on('virtual_cable_unplug', lambda: say('is forgotten'))
        await d.power_on()
        await d.set_discoverable('calls' not in WORDS)
        await d.set_connectable('calls' not in WORDS)
        follow(d)
        say('is ready', d.public_address)
        if 'calls' in WORDS:
            await asyncio.sleep(2)
            c = await d.connect(COMPUTER, transport=PhysicalTransport.BR_EDR)
            keyboard.connection = c
            await c.authenticate()
            await c.encrypt()
            await keyboard.connect_control_channel()
            await keyboard.connect_interrupt_channel()
            say('has called')
            if 'plug' in WORDS:
                await asyncio.sleep(2)
                keyboard.virtual_cable_unplug()
        while True:
            await asyncio.sleep(1)
            if keyboard.l2cap_intr_channel and 'plug' not in WORDS:
                for number, message in TYPED:
                    keyboard.send_data(bytes([number]) + message)


if 'debug' in WORDS:
    logging.basicConfig(level=logging.DEBUG)
asyncio.run({'le': le, 'classic': classic}[sys.argv[1]](int(sys.argv[2])))
