#!/usr/bin/env python3
"""Headphones from Google's Bluetooth program Bumble, for tests by hand. README.md says how.

    bumble_sound.py PORT FILE [WORDS]     on the adapter of serve.omg at this port; the sound goes to FILE, as it came (SBC)

WORDS, with commas between them: "late" (they say that they are 180 ms late), "loud" (their volume can be set, and they have
buttons for it), "buttons" (somebody presses some), "old" (the first version of the protocol for sound), "more" (they have other codecs
too, in front), "few" (they take 35 bits at most), "asks" (they open the channels and choose by themselves), "calls" (they call the computer, which knows them already),
"tired" (they stop by themselves after two seconds), "keys=FILE" (they remember the computer there), "debug".
"""
import asyncio
import logging
import sys

from bumble import a2dp, avc, avdtp, avrcp
from bumble.core import PhysicalTransport
from bumble.device import Device, DeviceConfiguration
from bumble.hci import Address
from bumble.pairing import PairingConfig, PairingDelegate
from bumble.transport import open_transport

COMPUTER = '00:11:22:33:44:55'
WORDS = sys.argv[3].split(',') if len(sys.argv) > 3 else []
KEYS = next((w[5:] for w in WORDS if w.startswith('keys=')), None)
SBC = a2dp.SbcMediaCodecInformation
KEY = avc.PassThroughCommandFrame.OperationId


def say(*what):
    print('PEER', *what, flush=True)


def everything(cls):
    return cls(sum(v.value for v in cls))


class Volume(avrcp.Delegate):
    async def set_absolute_volume(self, volume):
        self.volume = volume
        say('is told its volume', volume)

    async def on_key_event(self, key, pressed, data):
        say('is told a key', key, pressed)


def codec(most):
    return avdtp.MediaCodecCapabilities(
        media_type=avdtp.AVDTP_AUDIO_MEDIA_TYPE, media_codec_type=a2dp.A2DP_SBC_CODEC_TYPE,
        media_codec_information=SBC(
            sampling_frequency=everything(SBC.SamplingFrequency), channel_mode=everything(SBC.ChannelMode),
            block_length=everything(SBC.BlockLength), subbands=everything(SBC.Subbands),
            allocation_method=everything(SBC.AllocationMethod), minimum_bitpool_value=2, maximum_bitpool_value=most))


async def main(port, file):
    out = open(file, 'wb')
    async with await open_transport(f'tcp-client:127.0.0.1:{port}') as wire:
        config = DeviceConfiguration(
            name='Bumble sound', address=Address('F0:F1:F2:F3:F4:F6'), classic_enabled=True, le_enabled=False, class_of_device=0x240418,
            classic_ssp_enabled=True, classic_sc_enabled=False)
        if KEYS:
            config.keystore = 'JsonKeyStore:' + KEYS
        d = Device.from_config_with_hci(config, wire.source, wire.sink)
        d.pairing_config_factory = lambda c: PairingConfig(
            sc=False, mitm=False, bonding=True, delegate=PairingDelegate(PairingDelegate.IoCapability(3)))
        version = (1, 0) if 'old' in WORDS else (1, 3)
        d.sdp_service_records = {0x10001: a2dp.make_audio_sink_service_sdp_records(0x10001, version)}
        if 'loud' in WORDS or 'buttons' in WORDS:
            features = avrcp.TargetFeatures.CATEGORY_2
            d.sdp_service_records[0x10002] = avrcp.TargetServiceSdpRecord(0x10002, supported_features=features).to_service_attributes()
            d.sdp_service_records[0x10003] = avrcp.ControllerServiceSdpRecord(0x10003).to_service_attributes()
        delegate = Volume([avrcp.EventId.VOLUME_CHANGED] if 'loud' in WORDS else [])
        delegate.volume = 60
        remote = avrcp.Protocol(delegate)
        remote.listen(d)
        remote.on('start', lambda: say('has a channel for buttons'))
        remote.on('stop', lambda: say('has none any more'))
        got = {'packets': 0, 'last': None, 'gaps': 0, 'at': 0.0, 'longest': 0.0}

        def packet(p):
            now = asyncio.get_running_loop().time()
            if got['packets'] == 0:
                say('hears something:', p.payload[0] & 15, 'frames in', len(p.payload), 'bytes, with', p.payload[3], 'bits')
            elif p.sequence_number != (got['last'] + 1) % 65536:
                got['gaps'] += 1
            else:
                got['longest'] = max(got['longest'], now - got['at'])
            got['packets'] += 1
            got['last'] = p.sequence_number
            got['at'] = now
            out.write(p.payload[1:])

        def protocol(server):
            say('is asked about sound')
            if 'more' in WORDS:
                server.add_sink(avdtp.MediaCodecCapabilities(
                    media_type=avdtp.AVDTP_AUDIO_MEDIA_TYPE, media_codec_type=a2dp.A2DP_MPEG_2_4_AAC_CODEC_TYPE,
                    media_codec_information=a2dp.AacMediaCodecInformation(
                        everything(a2dp.AacMediaCodecInformation.ObjectType), everything(a2dp.AacMediaCodecInformation.SamplingFrequency),
                        everything(a2dp.AacMediaCodecInformation.Channels), 1, 256000)))
            sink = server.add_sink(codec(35 if 'few' in WORDS else 53))
            if 'late' in WORDS:
                sink.capabilities.append(avdtp.ServiceCapabilities(avdtp.AVDTP_DELAY_REPORTING_SERVICE_CATEGORY))

            async def is_late():
                try:
                    await server.send_command(avdtp.DelayReport_Command(sink.stream.remote_endpoint.seid, 1800))
                    say('has said how late it is')
                except Exception as e:
                    say('was not allowed to say how late it is:', e)

            def chosen():
                say('has', *[str(c) for c in sink.configuration])
                if 'late' in WORDS:
                    asyncio.create_task(is_late())

            def starts():
                say('starts')
                if 'tired' in WORDS:
                    asyncio.create_task(rests())

            async def rests():
                await asyncio.sleep(2)
                try:
                    await server.suspend([sink.stream.remote_endpoint.seid])
                    say('rests by itself')
                    sink.stream.change_state(avdtp.State.OPEN)
                except Exception as e:
                    say('must not rest:', e)

            def told():
                say(f'has heard {got["packets"]} packets, {got["gaps"]} gaps, at most {round(got["longest"] * 1000)} ms between two')
                got.update(packets=0, gaps=0, longest=0.0)
                out.flush()
            sink.on('configuration', chosen)
            sink.on('start', starts)
            sink.on('rtp_packet', packet)
            sink.on('suspend', lambda: (say('is to rest'), told()))
            sink.on('close', lambda: say('is closed'))
            sink.on('abort', lambda: say('is ended'))
            sink.on('rtp_channel_open', lambda: say('has a channel for sound'))
            sink.on('rtp_channel_close', lambda: (say('has none for sound any more'), told()))
        listener = avdtp.Listener.for_device(d, version)
        listener.on('connection', protocol)

        def connected(c):
            say('connected', c.peer_address)
            c.on('connection_encryption_change', lambda: say('encrypted', c.encryption))
            c.on('pairing', lambda keys: say('paired'))
            c.on('disconnection', lambda why: say('disconnected', why))
            c.on('mode_change', lambda: say('mode', c.classic_mode, c.classic_interval))
        d.on('connection', connected)
        await d.power_on()
        await d.set_discoverable('calls' not in WORDS)
        await d.set_connectable('calls' not in WORDS)
        say('is ready', d.public_address)
        if 'calls' in WORDS:
            await asyncio.sleep(2)
            c = await d.connect(COMPUTER, transport=PhysicalTransport.BR_EDR)
            await c.authenticate()
            await c.encrypt()
            if 'asks' in WORDS:
                p = await avdtp.Protocol.connect(c, version)
                listener.set_server(c, p)
                protocol(p)
                for place in await p.discover_remote_endpoints():
                    say('finds', place.seid, place.tsep, *[str(x) for x in place.capabilities])
                    s = p.local_endpoints[-1]
                    s.configuration = [avdtp.ServiceCapabilities(avdtp.AVDTP_MEDIA_TRANSPORT_SERVICE_CATEGORY), avdtp.MediaCodecCapabilities(
                        media_type=avdtp.AVDTP_AUDIO_MEDIA_TYPE, media_codec_type=a2dp.A2DP_SBC_CODEC_TYPE,
                        media_codec_information=SBC(SBC.SamplingFrequency.SF_48000, SBC.ChannelMode.JOINT_STEREO, SBC.BlockLength.BL_16,
                                                    SBC.Subbands.S_8, SBC.AllocationMethod.LOUDNESS, 2, 40))]
                    stream = await p.create_stream(s, place)
                    await stream.open()
                    s.stream = stream
                    s.on_rtp_channel_open()
            say('has called')
        while True:
            await asyncio.sleep(3)
            if remote.avctp_protocol and 'loud' in WORDS:
                delegate.volume = (delegate.volume + 9) % 128
                say('is made louder:', delegate.volume)
                remote.notify_volume_changed(delegate.volume)
            if remote.avctp_protocol and 'buttons' in WORDS:
                for key in (KEY.PLAY, KEY.PAUSE, KEY.FORWARD, KEY.VOLUME_UP, KEY.EJECT):
                    for down in (True, False):
                        r = await remote.send_key_event(key, down)
                        if down:
                            say('button', key.name, r.response.name)


if 'debug' in WORDS:
    logging.basicConfig(level=logging.DEBUG)
asyncio.run(main(int(sys.argv[1]), sys.argv[2]))
