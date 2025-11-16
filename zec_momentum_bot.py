from hyperliquid.info import Info
import time
import json
from datetime import datetime
from collections import deque

info = Info()

print("=== ZEC MOMENTUM SCALPER ===")
print("Strategy: RSI + MACD + Fixed S/R Levels")
print("Bot running... Press Ctrl+C to stop\n")

# Trading state
price_history = deque(maxlen=100)
active_trade = None
trade_cooldown = 0
status_file = 'dashboard_status.json'
stats = {'total_trades': 0, 'buys': 0, 'sells': 0, 'total_pnl': 0.0, 'wins': 0, 'losses': 0}

def update_dashboard(current_price):
    data = {
        'total_trades': stats['total_trades'],
        'buys': stats['buys'],
        'sells': stats['sells'],
        'total_pnl': round(stats['total_pnl'], 2),
        'wins': stats['wins'],
        'losses': stats['losses'],
        'open_position': None
    }
    if active_trade:
        pnl = (current_price - active_trade['entry']) if active_trade['type'] == 'LONG' else (active_trade['entry'] - current_price)
        data['open_position'] = {
            'type': active_trade['type'],
            'entry': round(active_trade['entry'], 2),
            'current_price': round(current_price, 2),
            'live_pnl': round(pnl, 2),
            'stop_loss': round(active_trade['stop_loss'], 2),
            'take_profit': round(active_trade['take_profit'], 2)
        }
    with open(status_file, 'w') as f:
        json.dump(data, f)

def calculate_rsi(prices, period=14):
    if len(prices) < period + 1:
        return 50
    gains = []
    losses = []
    for i in range(len(prices) - period, len(prices)):
        change = prices[i] - prices[i-1]
        if change > 0:
            gains.append(change)
            losses.append(0)
        else:
            gains.append(0)
            losses.append(abs(change))
    avg_gain = sum(gains) / period
    avg_loss = sum(losses) / period
    if avg_loss == 0:
        return 100
    rs = avg_gain / avg_loss
    rsi = 100 - (100 / (1 + rs))
    return rsi

def calculate_macd(prices):
    if len(prices) < 26:
        return 0
    ema12 = sum(list(prices)[-12:]) / 12
    ema26 = sum(list(prices)[-26:]) / 26
    macd = ema12 - ema26
    return macd

def find_support_resistance(prices):
    if len(prices) < 20:
        return None, None
    price_list = list(prices)
    support_levels = []
    resistance_levels = []
    for i in range(2, len(price_list) - 2):
        if (price_list[i] < price_list[i-1] and price_list[i] < price_list[i-2] and
            price_list[i] < price_list[i+1] and price_list[i] < price_list[i+2]):
            support_levels.append(price_list[i])
        if (price_list[i] > price_list[i-1] and price_list[i] > price_list[i-2] and
            price_list[i] > price_list[i+1] and price_list[i] > price_list[i+2]):
            resistance_levels.append(price_list[i])
    current_price = price_list[-1]
    support = max([s for s in support_levels if s < current_price], default=None)
    resistance = min([r for r in resistance_levels if r > current_price], default=None)
    return support, resistance

while True:
    try:
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        price_history.append(zec_price)
        
        update_dashboard(zec_price)
        
        if len(price_history) < 30:
            print(f"Gathering data... {len(price_history)}/30 prices collected")
            time.sleep(5)
            continue
        
        rsi = calculate_rsi(list(price_history))
        macd = calculate_macd(price_history)
        support, resistance = find_support_resistance(price_history)
        
        if not active_trade and trade_cooldown == 0:
            if rsi < 35 and macd > 0:
                if support and zec_price <= support + 1.0:
                    entry = zec_price
                    stop_loss = entry - 2.0
                    take_profit = entry + 3.0
                    active_trade = {
                        'type': 'LONG',
                        'entry': entry,
                        'stop_loss': stop_loss,
                        'take_profit': take_profit,
                        'time': datetime.now().isoformat()
                    }
                    stats['total_trades'] += 1
                    stats['buys'] += 1
                    print(f"\n🟢 LONG SIGNAL @ ${entry:.2f}")
                    print(f"   RSI: {rsi:.1f} | MACD: {macd:.3f}")
                    print(f"   SL: ${stop_loss:.2f} | TP: ${take_profit:.2f}\n")
            
            elif rsi > 65 and macd < 0:
                if resistance and zec_price >= resistance - 1.0:
                    entry = zec_price
                    stop_loss = entry + 2.0
                    take_profit = entry - 3.0
                    active_trade = {
                        'type': 'SHORT',
                        'entry': entry,
                        'stop_loss': stop_loss,
                        'take_profit': take_profit,
                        'time': datetime.now().isoformat()
                    }
                    stats['total_trades'] += 1
                    stats['sells'] += 1
                    print(f"\n🔴 SHORT SIGNAL @ ${entry:.2f}")
                    print(f"   RSI: {rsi:.1f} | MACD: {macd:.3f}")
                    print(f"   SL: ${stop_loss:.2f} | TP: ${take_profit:.2f}\n")
        
        if active_trade:
            pnl = 0
            exit_reason = None
            if active_trade['type'] == 'LONG':
                pnl = zec_price - active_trade['entry']
                if zec_price <= active_trade['stop_loss']:
                    exit_reason = "STOP LOSS"
                    trade_cooldown = 5
                    stats['losses'] += 1
                elif zec_price >= active_trade['take_profit']:
                    exit_reason = "TAKE PROFIT"
                    trade_cooldown = 2
                    stats['wins'] += 1
            else:
                pnl = active_trade['entry'] - zec_price
                if zec_price >= active_trade['stop_loss']:
                    exit_reason = "STOP LOSS"
                    trade_cooldown = 5
                    stats['losses'] += 1
                elif zec_price <= active_trade['take_profit']:
                    exit_reason = "TAKE PROFIT"
                    trade_cooldown = 2
                    stats['wins'] += 1
            
            if exit_reason:
                stats['total_pnl'] += pnl
                emoji = "✅" if pnl > 0 else "❌"
                print(f"\n{emoji} {exit_reason} - PnL: ${pnl:.2f} | Total: ${stats['total_pnl']:.2f}\n")
                active_trade = None
        
        status = f"${zec_price:.2f} | RSI: {rsi:.1f} | MACD: {macd:.3f}"
        if support and resistance:
            status += f" | S: ${support:.2f} R: ${resistance:.2f}"
        if active_trade:
            pnl = (zec_price - active_trade['entry']) if active_trade['type'] == 'LONG' else (active_trade['entry'] - zec_price)
            status += f" | {active_trade['type']} PnL: ${pnl:.2f}"
        if trade_cooldown > 0:
            status += f" | CD: {trade_cooldown}"
            trade_cooldown -= 1
        
        print(status)
        time.sleep(5)
        
    except KeyboardInterrupt:
        print("\n\nBot stopped by user")
        break
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
