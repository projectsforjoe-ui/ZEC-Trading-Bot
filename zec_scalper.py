from hyperliquid.info import Info
from hyperliquid.exchange import Exchange
import time

# Initialize
info = Info()
print("=== ZEC 1-Minute Scalper ===")
print("Strategy: Dynamic Support/Resistance Breakout")
print("Bot is running... Press Ctrl+C to stop")

# Trading state
active_trade = None
price_history = []
last_candle_time = None
trade_cooldown = 0

def calculate_support_resistance(prices):
    """Calculate dynamic support and resistance from recent price action"""
    if len(prices) < 20:
        return None, None
    
    recent = prices[-20:]  # Last 20 prices
    
    # Simple method: recent high/low with buffer
    resistance = max(recent) + 0.5
    support = min(recent) - 0.5
    
    return support, resistance

def calculate_stop_loss_take_profit(entry_price, is_long):
    """Calculate stop loss and take profit prices"""
    risk = 1.0  # $1 risk per trade
    if is_long:
        stop_loss = entry_price - risk
        take_profit = entry_price + (risk * 1.5)
    else:
        stop_loss = entry_price + risk
        take_profit = entry_price - (risk * 1.5)
    return stop_loss, take_profit

while True:
    try:
        # Get current ZEC price
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        # Add to price history
        price_history.append(zec_price)
        if len(price_history) > 100:  # Keep more history for better levels
            price_history.pop(0)
        
        # Calculate dynamic levels
        support, resistance = calculate_support_resistance(price_history)
        
        # Get current minute
        current_time = int(time.time())
        current_minute = current_time // 60
        
        # Show status with dynamic levels
        if support and resistance:
            status = f"Price: ${zec_price:.2f} | Res: ${resistance:.2f} | Sup: ${support:.2f}"
        else:
            status = f"Price: ${zec_price:.2f} | Gathering data..."
        
        # Decrease cooldown
        if trade_cooldown > 0:
            trade_cooldown -= 1
        
        # Check for new candle
        if last_candle_time != current_minute:
            if last_candle_time is not None and support and resistance:  # Have valid levels
                print(f"🎯 Candle Closed at ${zec_price:.2f}")
                
                # ENTRY LOGIC: Only trade with valid levels and no cooldown
                if not active_trade and trade_cooldown == 0:
                    if zec_price > resistance:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, True)
                        active_trade = {
                            'type': 'LONG', 
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit
                        }
                        print(f">>> 🟢 LONG SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Stop Loss: ${stop_loss:.2f} | Take Profit: ${take_profit:.2f}")
                        
                    elif zec_price < support:
                        stop_loss, take_profit = calculate_stop_loss_take_profit(zec_price, False)
                        active_trade = {
                            'type': 'SHORT', 
                            'entry': zec_price,
                            'stop_loss': stop_loss,
                            'take_profit': take_profit
                        }
                        print(f">>> 🔴 SHORT SIGNAL! Entry: ${zec_price:.2f}")
                        print(f"    Stop Loss: ${stop_loss:.2f} | Take Profit: ${take_profit:.2f}")
                    else:
                        print("   Price inside range - no trade")
            
            last_candle_time = current_minute
        
        # EXIT LOGIC
        if active_trade:
            if active_trade['type'] == 'LONG':
                if zec_price <= active_trade['stop_loss']:
                    pnl = zec_price - active_trade['entry']
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price >= active_trade['take_profit']:
                    pnl = zec_price - active_trade['entry']
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 1
            else:  # SHORT trade
                if zec_price >= active_trade['stop_loss']:
                    pnl = active_trade['entry'] - zec_price
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 3
                elif zec_price <= active_trade['take_profit']:
                    pnl = active_trade['entry'] - zec_price
                    print(f">>> ✅ TAKE PROFIT HIT! Gain: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 1
        
        # Show cooldown status
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
