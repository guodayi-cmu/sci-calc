#include "ExpressionBlock.h"

#include <iomanip>
#include <limits>
#include <sstream>
#include <utility>

ExpressionBlock::ExpressionBlock(int x, int y, int width, int height, Expression expression, std::string inputText)
    : UIElement(x, y, width, height), expression(std::move(expression)), input(std::move(inputText)) {
    this -> inputText.setText(this -> input);
    this -> inputText.setWidth(110);
    long double tmp = this -> expression.evaluateExpression();
    this -> ans.setText(numToStr(tmp));
    this -> ans.init();

    // Preserve full long double precision when copying answers from history.
    std::ostringstream preciseResult;
    preciseResult << std::setprecision(std::numeric_limits<long double>::max_digits10) << tmp;
    this -> rawRes = preciseResult.str();
    this -> doTransition = false;
}

std::string ExpressionBlock::getInput() {
    return this -> input;
}

void ExpressionBlock::activate() {
    clipboard = this -> rawRes;
}

void ExpressionBlock::draw() {
    this -> inputText.setX(this -> x);
    this -> inputText.setY(this -> y);

    this -> ans.setX(this -> x + 195 - ans.getStr().size() * 5);
    this -> ans.setY(this -> y);

    this -> inputText.draw();
    this -> ans.draw();
}

void ExpressionBlock::update() {
    draw();
    clipboard = this -> rawRes;
    goBack();
}
