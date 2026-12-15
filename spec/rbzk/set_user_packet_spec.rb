# frozen_string_literal: true

require 'spec_helper'

# The device reads the user record by byte offset, so multi-byte text
# (Arabic is 2 bytes per letter in UTF-8) must not move the later fields.
RSpec.describe RBZK::ZK, '#set_user packet layout' do
  let(:zk) { described_class.new('127.0.0.1', force_udp: true, omit_ping: true) }
  let(:sent) { [] }

  before do
    zk.instance_variable_set(:@connected, true)
    allow(zk).to receive(:refresh_data).and_return(true)
    allow(zk).to receive(:send_command) do |_command, command_string = ''.b, _response_size = 8|
      sent << command_string
      { status: true, code: RBZK::Constants::CMD_ACK_OK }
    end
  end

  def packet(**attrs)
    zk.set_user(**{ uid: 7, user_id: '42' }.merge(attrs))
    sent.last.b
  end

  # NUL-padded field, read back as text
  def field(data, offset, length)
    data.byteslice(offset, length).sub(/\x00+\z/n, '').force_encoding('UTF-8')
  end

  let(:arabic_name) { 'محمد عبد الرحمن الأنصاري' } # 24 characters, 45 bytes

  context 'with the 72-byte layout' do
    before { zk.instance_variable_set(:@user_packet_size, 72) }

    it 'keeps the size and offsets with an Arabic name' do
      data = packet(name: arabic_name, group_id: '3', card: 99)

      expect(data.bytesize).to eq(72)
      expect(field(data, 11, 24)).to eq('محمد عبد الرح')
      expect(data.byteslice(35, 4).unpack1('L<')).to eq(99)
      expect(field(data, 40, 7)).to eq('3')
      expect(field(data, 48, 24)).to eq('42')
    end

    it 'never splits a character when the limit falls inside it' do
      data = packet(name: "a#{'م' * 20}", password: 'م' * 8, group_id: 'م' * 7, user_id: "a#{'م' * 20}")

      expect(data.bytesize).to eq(72)
      expect(field(data, 3, 8)).to eq('م' * 4)
      expect(field(data, 11, 24)).to eq("a#{'م' * 11}")
      expect(field(data, 40, 7)).to eq('م' * 3)
      expect(field(data, 48, 24)).to eq("a#{'م' * 11}")
    end

    it 'joins high binary bytes and Arabic text without an encoding clash' do
      data = packet(uid: 200, name: 'محمد', card: 0xFFEEDDCC)

      expect(data.bytesize).to eq(72)
      expect(data.byteslice(0, 2).unpack1('S<')).to eq(200)
      expect(field(data, 11, 24)).to eq('محمد')
    end

    it 'leaves a Latin record unchanged' do
      data = packet(name: 'Test User', password: '1234', group_id: '1', card: 5)

      expected = [ 7, 0, '1234', 'Test User', 5, '1', '42' ].pack('S<Ca8a24L<xa7xa24')
      expect(data).to eq(expected)
    end
  end

  context 'with the 28-byte layout' do
    before { zk.instance_variable_set(:@user_packet_size, 28) }

    it 'matches the 28-byte record that get_users reads' do
      data = packet(name: 'Sam', password: '12', group_id: '3', card: 99)

      expect(data.bytesize).to eq(28)
      expect(data.unpack('S<Ca5a8L<xCs<L<').values_at(5, 6, 7)).to eq([ 3, 0, 42 ])
    end

    it 'cuts name and password by bytes without splitting a character' do
      data = packet(uid: 200, name: "a#{'م' * 8}", password: 'م' * 5)

      expect(data.bytesize).to eq(28)
      expect(field(data, 3, 5)).to eq('م' * 2)
      expect(field(data, 8, 8)).to eq("a#{'م' * 3}")
      expect(data.byteslice(24, 4).unpack1('L<')).to eq(42)
    end
  end

  # Feed the record set_user sent back through get_users
  describe 'reading the record back with get_users' do
    def read_back(size, **attrs)
      zk.instance_variable_set(:@user_packet_size, size)
      data = packet(**attrs)
      allow(zk).to receive(:read_sizes) { zk.instance_variable_set(:@users, 1) }
      response = [ data.bytesize ].pack('L<') + data
      allow(zk).to receive(:read_with_buffer).and_return([ response, response.bytesize ])
      zk.get_users.first
    end

    it 'returns the Arabic fields of a 72-byte record' do
      user = read_back(72, name: 'محمد الخطيب', password: 'سر', group_id: '3', card: 99)

      expect(user).to have_attributes(uid: 7, name: 'محمد الخطيب', password: 'سر',
                                      group_id: '3', user_id: '42', card: 99)
    end

    it 'returns a cut name as valid text' do
      user = read_back(72, name: "a#{'م' * 20}")

      expect(user.name).to eq("a#{'م' * 11}")
      expect(user.name).to be_valid_encoding
      expect(user.user_id).to eq('42')
    end

    it 'returns the fields of a 28-byte record' do
      user = read_back(28, name: 'محمد', password: '12', group_id: '3', card: 99)

      expect(user).to have_attributes(uid: 7, name: 'محمد', password: '12',
                                      group_id: '3', user_id: '42', card: 99)
    end
  end
end
