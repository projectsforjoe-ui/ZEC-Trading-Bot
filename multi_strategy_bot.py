from hyperliquid.info import Info
import time
import json
from datetime import datetime

print("=== ZEC Multi-Strategy Bot ===")
print("Running: 1-min + 15-min Breakout Strategies")
print("Bot is running... Press Ctrl+C to stop")

info = Info()
active_trades = {}
price_history = []
last_1min_candle = None
last_15min_candle = None
trade_cooldown = 0

def calculate_support_resistance(prices, lookback=20):
    if len(prices) < lookback:
        return None, None
    recent = prices[-lookback:]
    resistance = max(recent) + 0.5
    support = min(recent) - 0.5
    return support, resistance

def calculate_stop_loss_take_profit(entry_price, is_long):
    risk = 1.0
    if is_long:
        stop_loss = entry_price - risk
        take_profit = entry_price + (risk * 1.5)
    else:
        stop_loss = entry_price + risk
        take_profit = entry_price - (risk * 1.5)
    return stop_loss, take_profit

while True:
    try:
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        price_history.append(zec_price)
        if len(price_history) > 200:
            price_history.pop(0)
        
        current_time = int(time.time())
        current_1min = current_time // 60
        current_15min = current_time // 900
        
        # Calculate levels for both strategies
        support_1min, resistance_1min = calculate_support_resistance(price_history[-30:])
        support_15min, resistance_15min = calculate_support_resistance(price_history)
        
        # Update dashboard
        dashboard_data = {
            'timestamp': datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            'active_trades': active_trades,
            'statistics': {'total_trades': len(active_trades), 'total_pnl': 0.0},
            'market_status': {
                'price': zec_price,
                '1min_support': support_1min,
                '1min_resistance': resistance_1min,
                '15min_support': support_15min,
                '15min_resistance': resistance_15min
            }
        }
        with open('dashboard_status.json', 'w') as f:
            json.dump(dashboard_data, f, indent=2)
        
        # Strategy 1: 1-minute breakout
        if last_1min_candle != current_1min:
            if last_1min_candle is not None and support_1min and resistance_1min:
                print(f"🎯 1-min Candle Closed at ${zec_price:.2f}")
                
                if "1min" not in active_trades and trade_cooldown == 0:
                    if zec_price > resistance_1min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trades["1min"] = {
                            'type': 'LONG', 'entry': zec_price, 'timeframe': '1min',
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🟢 1-min LONG! Entry: ${zec_price:.2f}")
                        
                    elif zec_price < support_1min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trades["1min"] = {
                            'type': 'SHORT', 'entry': zec_price, 'timeframe': '1min', 
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🔴 1-min SHORT! Entry: ${zec_price:.2f}")
            
            last_1min_candle = current_1min
        
        # Strategy 2: 15-minute breakout  
        if last_15min_candle != current_15min:
            if last_15min_candle is not None and support_15min and resistance_15min:
                print(f"🎯🎯 15-min Candle Closed at ${zec_price:.2f}")
                
                if "15min" not in active_trades and trade_cooldown == 0:
                    if zec_price > resistance_15min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trades["15min"] = {
                            'type': 'LONG', 'entry': zec_price, 'timeframe': '15min',
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🟢🟢 15-min LONG! Entry: ${zec_price:.2f}")
                        
                    elif zec_price < support_15min:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trades["15min"] = {
                            'type': 'SHORT', 'entry': zec_price, 'timeframe': '15min',
                            'stop_loss': stop_loss, 'take_profit': take_profit
                        }
                        print(f">>> 🔴🔴 15-min SHORT! Entry: ${zec_price:.2f}")
            
            last_15min_candle = current_15min
        
        # Show status (FIXED: support first, then resistance)
        if support_1min and resistance_1min and support_15min and resistance_15min:
            status = f"Price: ${zec_price:.2f} | 1min: ${support_1min:.2f}/${resistance_1min:.2f} | 15min: ${support_15min:.2f}/${resistance_15min:.2f}"
        else:
            status = f"Price: ${zec_price:.2f} | Gathering data..."
        
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
